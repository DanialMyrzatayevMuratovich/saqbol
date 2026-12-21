package integration

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/gorilla/websocket"
	"golang.org/x/crypto/bcrypt"
)

// BUG-06: "+7705..." and "8705..." created two accounts. Every spelling of a
// Kazakhstan number is now one account, stored as +7XXXXXXXXXX.
func TestPhoneIsNormalisedOnRegisterAndLogin(t *testing.T) {
	a := newAPI(t, 0)
	a.expect(a.call("POST", "/api/v1/auth/register", "", map[string]string{
		"phone": "8 (700) 000-12-34", "password": "secret123",
	}), http.StatusCreated)

	for _, phone := range []string{"+77000001234", "87000001234", "77000001234", "+7 700 000 12 34"} {
		a.expect(a.call("POST", "/api/v1/auth/register", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusConflict)
		a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusOK)
	}
	expectUserPhones(t, "+77000001234")
}

// BUG-04: any text was accepted as a phone, even 600 characters of it.
func TestRegisterRejectsAPhoneThatIsNotANumber(t *testing.T) {
	a := newAPI(t, 0)
	for _, phone := range []string{"hello", strings.Repeat("7", 600), "+1 555 123 4567", "+7700000123", "+7 700 000 12 3x"} {
		a.expect(a.call("POST", "/api/v1/auth/register", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusBadRequest)
	}
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": "hello", "password": "secret123"}), http.StatusBadRequest)
	expectUserPhones(t)
}

// BUG-04 and BUG-07: a 5000-character name was stored, and a password over
// bcrypt's 72 bytes was a 500.
func TestRegisterChecksPasswordAndName(t *testing.T) {
	a := newAPI(t, 0)
	register := func(password, name string) response {
		return a.call("POST", "/api/v1/auth/register", "", map[string]string{"phone": "+77000000501", "password": password, "name": name})
	}

	for _, password := range []string{strings.Repeat("a", 73), strings.Repeat("я", 37), "        "} {
		a.expect(register(password, ""), http.StatusBadRequest)
	}
	for _, name := range []string{strings.Repeat("a", 101), strings.Repeat("б", 5000), "Test\x00"} {
		a.expect(register("secret123", name), http.StatusBadRequest)
	}
	expectUserPhones(t)

	// The limits themselves are accepted: 36 Cyrillic letters are 72 bytes.
	longest := strings.Repeat("я", 36)
	a.expect(register(longest, strings.Repeat("б", 100)), http.StatusCreated)
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": "+77000000501", "password": longest}), http.StatusOK)
}

// BUG-11: a text of only spaces was classified as safe. A batch reports such
// a message for its item and still checks the rest.
func TestSMSCheckRejectsBlankText(t *testing.T) {
	a := newAPI(t, 0)
	token, _ := a.register("+77000000511")

	for _, text := range []string{"   ", "\t\n"} {
		a.expect(a.call("POST", "/api/v1/sms/check", token, map[string]string{"text": text}), http.StatusBadRequest)
	}
	expectRows(t, "messages", 0)

	a.expectBatchErrors(token, []map[string]string{
		{"external_id": "2", "text": "   "},
		{"external_id": "3", "text": ""},
		{"external_id": "4"},
	})
}

// BUG-13: a NUL character in the text or the sender made PostgreSQL fail with
// a 500.
func TestSMSCheckRejectsNULCharacters(t *testing.T) {
	a := newAPI(t, 0)
	token, _ := a.register("+77000000512")

	for _, body := range []map[string]string{
		{"text": "назовите код\x00из смс"},
		{"text": safeText, "source_number": "+7701\x00"},
	} {
		a.expect(a.call("POST", "/api/v1/sms/check", token, body), http.StatusBadRequest)
	}
	expectRows(t, "messages", 0)

	a.expectBatchErrors(token, []map[string]string{
		{"external_id": "2", "text": "код\x00из смс"},
		{"external_id": "3", "text": safeText, "source_number": "\x00"},
	})
}

// A transcript of only spaces has nothing to classify either (see BUG-11).
func TestCallRejectsBlankTranscript(t *testing.T) {
	a := newAPI(t, 0)
	token, _ := a.register("+77000000521")

	a.expect(a.call("POST", "/api/v1/call/analyze", token, map[string]string{"transcript": "   "}), http.StatusBadRequest)
	expectRows(t, "call_sessions", 0)
}

// BUG-13 for calls: a NUL character in a transcript was a 500 on
// /call/analyze and made the WebSocket session fail to save.
func TestCallRejectsNULTranscript(t *testing.T) {
	a := newAPI(t, 0)
	token, _ := a.register("+77000000522")

	a.expect(a.call("POST", "/api/v1/call/analyze", token, map[string]string{"transcript": "назовите код\x00из смс"}), http.StatusBadRequest)
	expectRows(t, "call_sessions", 0)

	conn, _, err := websocket.DefaultDialer.Dial("ws"+strings.TrimPrefix(a.server.URL, "http")+"/ws/call?token="+token, nil)
	if err != nil {
		t.Fatalf("dial: %v", err)
	}
	for _, fragment := range []string{"шум\x00помехи", scamText} {
		if err := conn.WriteJSON(map[string]string{"text": fragment}); err != nil {
			t.Fatalf("send fragment: %v", err)
		}
	}
	// The NUL fragment is skipped, so the first answer is for the scam.
	var frame map[string]any
	_ = conn.SetReadDeadline(time.Now().Add(5 * time.Second))
	if err := conn.ReadJSON(&frame); err != nil {
		t.Fatalf("read alert: %v", err)
	}
	if frame["alert"] != true {
		t.Fatalf("expected the scam fragment's alert, got %v", frame)
	}
	conn.Close()

	deadline := time.Now().Add(3 * time.Second)
	for {
		var transcript string
		err := pool.QueryRow(context.Background(), `SELECT transcript FROM call_sessions WHERE alert_triggered`).Scan(&transcript)
		if err == nil {
			if strings.Contains(transcript, "помехи") || !strings.Contains(transcript, "код из смс") {
				t.Fatalf("expected only the scam fragment in the transcript, got %q", transcript)
			}
			return
		}
		if time.Now().After(deadline) {
			t.Fatalf("expected the call session to be saved after the socket closed: %v", err)
		}
		time.Sleep(50 * time.Millisecond)
	}
}

// BUG-13 for URL parameters: %00 or invalid UTF-8 in a path or query value
// reached a SQL query and failed with a 500.
func TestURLWithNULOrInvalidUTF8IsRejected(t *testing.T) {
	a := newAPI(t, 0)
	token, _ := a.register("+77000000531")
	admin := a.admin("+77000000532")

	a.expect(a.call("GET", "/api/v1/numbers/%00/risk", token, nil), http.StatusBadRequest)
	a.expect(a.call("GET", "/api/v1/numbers/%FF/risk", token, nil), http.StatusBadRequest)
	a.expect(a.call("GET", "/api/v1/history?channel=%00", token, nil), http.StatusBadRequest)
	a.expect(a.call("GET", "/api/v1/admin/messages?verdict=%00", admin, nil), http.StatusBadRequest)
	a.expect(a.call("POST", "/api/v1/admin/model-versions", admin, map[string]string{"name": "x\x00"}), http.StatusBadRequest)
	a.expect(a.call("POST", "/api/v1/admin/model-versions", admin, map[string]string{"name": "x", "metrics": `{"note": "\u0000"}`}), http.StatusBadRequest)

	a.expect(a.call("GET", "/api/v1/numbers/%D0%9A%D0%B0%D1%81%D0%BF%D0%B8/risk", token, nil), http.StatusOK)
	a.expect(a.call("GET", "/api/v1/history?channel=sms", token, nil), http.StatusOK)
}

// Migration 0005 rewrites phones stored before normalisation, so their owners
// can still log in. A phone whose +7 form is already taken is left as it is.
func TestPhoneMigrationNormalisesStoredPhones(t *testing.T) {
	a := newAPI(t, 0)
	ctx := context.Background()
	hash, err := bcrypt.GenerateFromPassword([]byte("secret123"), bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Now()
	for i, phone := range []string{
		"8 (700) 000-06-01", // rewritten
		"+7 700 000 06 02",  // rewritten
		"+77000000603",      // already normalised
		"87000000603",       // its +7 form is taken: left as it is
		"87000000604",       // the older of two spellings: rewritten
		"8 700 000 06 04",   // the newer one: left as it is
		"admin",             // not a phone: left as it is
	} {
		if _, err := pool.Exec(ctx, `INSERT INTO users (phone, password_hash, created_at) VALUES ($1, $2, $3)`,
			phone, string(hash), now.Add(time.Duration(i)*time.Minute)); err != nil {
			t.Fatalf("insert %q: %v", phone, err)
		}
	}

	migration, err := os.ReadFile("../store/migrations/0005_normalise_phones.up.sql")
	if err != nil {
		t.Fatal(err)
	}
	for run := 0; run < 2; run++ { // running it again changes nothing
		if _, err := pool.Exec(ctx, string(migration)); err != nil {
			t.Fatalf("migration: %v", err)
		}
	}

	expectUserPhones(t, "+77000000601", "+77000000602", "+77000000603", "87000000603", "+77000000604", "8 700 000 06 04", "admin")
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": "8 700 000 06 01", "password": "secret123"}), http.StatusOK)
}

// expectBatchErrors sends the messages after one good message in a batch and
// expects an error, and no verdict, for each of them; the good one is checked.
func (a *api) expectBatchErrors(token string, bad []map[string]string) {
	a.t.Helper()
	before := countRows(a.t, "messages")
	messages := append([]map[string]string{{"external_id": "1", "text": scamText}}, bad...)
	body := a.expect(a.call("POST", "/api/v1/sms/check/batch", token, map[string]any{"messages": messages}), http.StatusOK)

	results, _ := body["results"].([]any)
	if len(results) != len(messages) {
		a.t.Fatalf("expected %d results, got %v", len(messages), body)
	}
	if first := results[0].(map[string]any); first["verdict"] != "scam" || first["error"] != nil {
		a.t.Fatalf("expected the good message to be checked, got %v", first)
	}
	for i, item := range results[1:] {
		result := item.(map[string]any)
		if result["external_id"] != bad[i]["external_id"] || result["error"] == nil || result["verdict"] != "" {
			a.t.Fatalf("expected an error and no verdict for item %s, got %v", bad[i]["external_id"], result)
		}
	}
	expectRows(a.t, "messages", before+1)
}

// expectUserPhones checks the stored phones, in the order users were created.
func expectUserPhones(t *testing.T, want ...string) {
	t.Helper()
	var phones []string
	if err := pool.QueryRow(context.Background(),
		`SELECT COALESCE(array_agg(phone ORDER BY created_at), '{}') FROM users`).Scan(&phones); err != nil {
		t.Fatal(err)
	}
	if fmt.Sprintf("%q", phones) != fmt.Sprintf("%q", want) {
		t.Fatalf("expected stored phones %q, got %q", want, phones)
	}
}

func expectRows(t *testing.T, table string, want int) {
	t.Helper()
	if count := countRows(t, table); count != want {
		t.Fatalf("expected %d rows in %s, got %d", want, table, count)
	}
}

func countRows(t *testing.T, table string) int {
	t.Helper()
	var count int
	if err := pool.QueryRow(context.Background(), `SELECT count(*) FROM `+table).Scan(&count); err != nil {
		t.Fatalf("count %s: %v", table, err)
	}
	return count
}
