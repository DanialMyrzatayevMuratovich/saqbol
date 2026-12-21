package integration

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"sync"
	"testing"

	"github.com/jackc/pgx/v5"
)

// BUG-02: twelve checks of one scam SMS by one account moved its sender from
// 0.2 to 1.0, past the 0.6 at which other users get a call warning.
func TestRepeatedChecksRaiseANumberOncePerUser(t *testing.T) {
	a := newAPI(t, 0)
	first, _ := a.register("+77000000301")
	second, _ := a.register("+77000000302")
	const number = "+77015550301"
	scam := map[string]string{"text": scamText, "source_number": number}

	for i := 0; i < 12; i++ {
		a.expect(a.call("POST", "/api/v1/sms/check", first, scam), http.StatusOK)
	}
	a.expect(a.call("POST", "/api/v1/sms/check/batch", first, map[string]any{
		"messages": []map[string]string{scam, scam, scam},
	}), http.StatusOK)
	a.expectReputation(first, number, 0.2, 1)

	a.expect(a.call("POST", "/api/v1/sms/check", second, scam), http.StatusOK)
	a.expectReputation(first, number, 0.4, 2)
}

// Parallel checks cannot count twice: a user's report on a number is unique,
// and every recount runs under the number's row lock, so none is lost either.
func TestConcurrentChecksCountOnce(t *testing.T) {
	a := newAPI(t, 0)
	owner, _ := a.register("+77000000331")

	const checked = "+77015550331"
	statuses := a.postInParallel(10, func(int) (string, string, any) {
		return "/api/v1/sms/check", owner, map[string]string{"text": scamText, "source_number": checked}
	})
	expectStatusCounts(t, statuses, map[int]int{http.StatusOK: 10})
	a.expectReputation(owner, checked, 0.2, 1)

	const shared = "+77015550332"
	tokens := make([]string, 4)
	for i := range tokens {
		tokens[i], _ = a.register(fmt.Sprintf("+7700000034%d", i))
	}
	statuses = a.postInParallel(len(tokens), func(i int) (string, string, any) {
		return "/api/v1/sms/check", tokens[i], map[string]string{"text": scamText, "source_number": shared}
	})
	expectStatusCounts(t, statuses, map[int]int{http.StatusOK: len(tokens)})
	a.expectReputation(owner, shared, 0.8, 4)
}

// Migration 0004 runs over data the old code left behind: a number pushed to
// 1.0 by one account checking the same scam twice (BUG-02). It records one
// report per user and recounts the number from them. It runs in its own
// schema, so the API tests' tables are not touched.
func TestReputationMigrationCleansUpOldData(t *testing.T) {
	if pool == nil {
		t.Skip("integration tests skipped: set TEST_DATABASE_URL and TEST_REDIS_URL")
	}
	ctx := context.Background()
	conn, err := pgx.Connect(ctx, os.Getenv("TEST_DATABASE_URL"))
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	const schema = "migration_0004_test"
	t.Cleanup(func() {
		_, _ = conn.Exec(context.Background(), "DROP SCHEMA IF EXISTS "+schema+" CASCADE", pgx.QueryExecModeSimpleProtocol)
		conn.Close(context.Background())
	})
	exec := func(sql string) {
		t.Helper()
		if _, err := conn.Exec(ctx, sql, pgx.QueryExecModeSimpleProtocol); err != nil {
			t.Fatalf("%s: %v", sql, err)
		}
	}
	exec("DROP SCHEMA IF EXISTS " + schema + " CASCADE")
	exec("CREATE SCHEMA " + schema)
	exec("SET search_path TO " + schema)

	files, err := filepath.Glob("../store/migrations/*.up.sql")
	if err != nil || len(files) == 0 {
		t.Fatalf("find migrations: %v", err)
	}
	sort.Strings(files)
	apply := func(after bool) {
		for _, file := range files {
			if (filepath.Base(file) >= "0004") != after {
				continue
			}
			content, err := os.ReadFile(file)
			if err != nil {
				t.Fatalf("read %s: %v", file, err)
			}
			exec(string(content))
		}
	}
	apply(false)

	// User 1 checked the same scam SMS twice, user 2 a safe message from the
	// same number, user 3 the scam once.
	exec(`INSERT INTO users (id, phone, password_hash) VALUES
		('00000000-0000-0000-0000-000000000001', '+77000000401', 'x'),
		('00000000-0000-0000-0000-000000000002', '+77000000402', 'x'),
		('00000000-0000-0000-0000-000000000003', '+77000000403', 'x')`)
	exec(`INSERT INTO messages (id, user_id, channel, raw_text, source_number, verdict) VALUES
		('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', 'sms', 'scam', '+77015550401', 'scam'),
		('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001', 'sms', 'scam', '+77015550401', 'scam'),
		('10000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000002', 'sms', 'safe', '+77015550401', 'safe'),
		('10000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000003', 'sms', 'scam', '+77015550401', 'scam')`)
	exec(`INSERT INTO numbers (number, reports_count, risk_score) VALUES ('+77015550401', 7, 1.0)`)

	apply(true)

	var says string
	if err := conn.QueryRow(ctx, `
		SELECT string_agg(right(user_id::text, 1) || ':' || scam::text, ' ' ORDER BY user_id)
		FROM number_reports WHERE number = '+77015550401'`).Scan(&says); err != nil {
		t.Fatal(err)
	}
	if says != "1:true 3:true" {
		t.Fatalf("expected one scam report each from users 1 and 3, got %q", says)
	}

	var count int
	var risk float64
	if err := conn.QueryRow(ctx, `SELECT reports_count, risk_score FROM numbers WHERE number = '+77015550401'`).Scan(&count, &risk); err != nil {
		t.Fatal(err)
	}
	if count != 2 || math.Abs(risk-0.4) > 1e-9 {
		t.Fatalf("expected the number recounted to 2 reports and 0.4, got %d and %v", count, risk)
	}
}

// reputation reads a number's risk score and report count through the API.
func (a *api) reputation(token, number string) (float64, int) {
	a.t.Helper()
	body := a.expect(a.call("GET", "/api/v1/numbers/"+number+"/risk", token, nil), http.StatusOK)
	risk, _ := body["risk_score"].(float64)
	reports, _ := body["reports_count"].(float64)
	return risk, int(reports)
}

func (a *api) expectReputation(token, number string, risk float64, reports int) {
	a.t.Helper()
	gotRisk, gotReports := a.reputation(token, number)
	if math.Abs(gotRisk-risk) > 1e-9 || gotReports != reports {
		a.t.Fatalf("number %s: expected risk %v with %d reports, got %v with %d", number, risk, reports, gotRisk, gotReports)
	}
}

// postInParallel sends n POST requests at the same moment and returns their
// status codes. It does not use a.call: t.Fatalf must not run outside the
// test's goroutine.
func (a *api) postInParallel(n int, request func(i int) (path, token string, body any)) []int {
	a.t.Helper()
	statuses := make([]int, n)
	errs := make([]error, n)
	var ready, done sync.WaitGroup
	ready.Add(1)
	for i := 0; i < n; i++ {
		path, token, body := request(i)
		encoded, err := json.Marshal(body)
		if err != nil {
			a.t.Fatalf("encode body: %v", err)
		}
		done.Add(1)
		go func(i int) {
			defer done.Done()
			req, err := http.NewRequest("POST", a.server.URL+path, bytes.NewReader(encoded))
			if err != nil {
				errs[i] = err
				return
			}
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", "Bearer "+token)
			ready.Wait()
			resp, err := http.DefaultClient.Do(req)
			if err != nil {
				errs[i] = err
				return
			}
			resp.Body.Close()
			statuses[i] = resp.StatusCode
		}(i)
	}
	ready.Done()
	done.Wait()
	if err := errors.Join(errs...); err != nil {
		a.t.Fatalf("parallel requests: %v", err)
	}
	return statuses
}

func expectStatusCounts(t *testing.T, statuses []int, want map[int]int) {
	t.Helper()
	got := map[int]int{}
	for _, status := range statuses {
		got[status]++
	}
	if fmt.Sprint(got) != fmt.Sprint(want) {
		t.Fatalf("expected status counts %v, got %v", want, got)
	}
}
