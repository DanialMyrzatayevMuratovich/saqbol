package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

// batchServer answers every inbox-scan request with HTTP 200 and the items built by item(i),
// like the backend does even when individual messages fail.
func batchServer(t *testing.T, item func(i int, id string) batchItem) *httptest.Server {
	t.Helper()
	return httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var req struct {
			Messages []struct {
				ExternalID string `json:"external_id"`
			} `json:"messages"`
		}
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			t.Errorf("decode request: %v", err)
		}
		results := make([]batchItem, 0, len(req.Messages))
		for i, m := range req.Messages {
			results = append(results, item(i, m.ExternalID))
		}
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]any{"results": results})
	}))
}

func scan(t *testing.T, srv *httptest.Server) batchRun {
	t.Helper()
	body, ids := batchBody()
	return scanOnce(srv.Client(), srv.URL, "token", body, ids)
}

func TestScanAllVerdictsIsSuccessful(t *testing.T) {
	srv := batchServer(t, func(i int, id string) batchItem {
		return batchItem{ExternalID: id, Verdict: []string{"safe", "suspicious", "scam"}[i%3]}
	})
	defer srv.Close()

	run := scan(t, srv)
	if !run.ok() || run.failedItems != 0 || run.items != batchSize {
		t.Fatalf("want a complete scan, got %+v", run)
	}
	if run.duration <= 0 {
		t.Fatalf("a successful scan must be timed, got %s", run.duration)
	}
	if got := describeBatch(run); strings.Contains(got, "FAILED") {
		t.Fatalf("report line %q", got)
	}
}

// Regression for the review of PR #23: an HTTP 200 envelope whose items are all errors was
// accepted as one fast successful scan.
func TestScanAllErrorsIn200IsFailed(t *testing.T) {
	srv := batchServer(t, func(_ int, id string) batchItem {
		return batchItem{ExternalID: id, Error: "failed to check message"}
	})
	defer srv.Close()

	run := scan(t, srv)
	if run.ok() {
		t.Fatal("a scan where every item failed must not count as successful")
	}
	if run.failedItems != batchSize {
		t.Fatalf("failed items: want %d, got %d", batchSize, run.failedItems)
	}
	if got := describeBatch(run); !strings.Contains(got, "FAILED") || !strings.Contains(got, "not timed") {
		t.Fatalf("report line %q must mark the run as failed and untimed", got)
	}
}

func TestScanMixedErrorsIn200IsFailed(t *testing.T) {
	srv := batchServer(t, func(i int, id string) batchItem {
		if i%25 == 0 { // items 0, 25, 50, 75
			return batchItem{ExternalID: id, Error: "failed to check message"}
		}
		return batchItem{ExternalID: id, Verdict: "safe"}
	})
	defer srv.Close()

	run := scan(t, srv)
	if run.ok() || run.failedItems != 4 {
		t.Fatalf("want 4 failed items and a failed scan, got %+v", run)
	}
	if got := describeBatch(run); !strings.Contains(got, "4 of 100") {
		t.Fatalf("report line %q must count the failed items", got)
	}
}

func TestScanUnknownOrEmptyVerdictIsFailed(t *testing.T) {
	srv := batchServer(t, func(i int, id string) batchItem {
		switch i {
		case 1:
			return batchItem{ExternalID: id} // no verdict, no error
		case 2:
			return batchItem{ExternalID: id, Verdict: "maybe"}
		}
		return batchItem{ExternalID: id, Verdict: "scam"}
	})
	defer srv.Close()

	if run := scan(t, srv); run.ok() || run.failedItems != 2 {
		t.Fatalf("want 2 failed items, got %+v", run)
	}
}

func TestScanMissingAndDuplicateItemsAreFailed(t *testing.T) {
	ids := []string{"0", "1", "2"}
	items := []batchItem{
		{ExternalID: "0", Verdict: "safe"},
		{ExternalID: "0", Verdict: "safe"}, // duplicate stands in for the missing "1"
		{ExternalID: "2", Verdict: "scam"},
	}
	run := validateBatch(items, ids)
	if run.ok() || run.failedItems != 2 {
		t.Fatalf("duplicate and missing id: want 2 failed items, got %+v", run)
	}

	run = validateBatch(items[:2], ids)
	if run.ok() || run.err == nil {
		t.Fatalf("a short response must be an error, got %+v", run)
	}
}

func TestScanBadResponsesAreFailed(t *testing.T) {
	cases := map[string]http.HandlerFunc{
		"invalid JSON": func(w http.ResponseWriter, _ *http.Request) {
			_, _ = w.Write([]byte(`{"results": [`))
		},
		"HTTP 500": func(w http.ResponseWriter, _ *http.Request) {
			w.WriteHeader(http.StatusInternalServerError)
			_, _ = w.Write([]byte(`{"error":"internal"}`))
		},
	}
	for name, handler := range cases {
		t.Run(name, func(t *testing.T) {
			srv := httptest.NewServer(handler)
			defer srv.Close()
			run := scan(t, srv)
			if run.ok() || run.err == nil || run.failedItems != batchSize {
				t.Fatalf("want a failed run, got %+v", run)
			}
		})
	}
}

func TestMeasureBatchesKeepsFailedRuns(t *testing.T) {
	calls := 0
	srv := batchServer(t, func(i int, id string) batchItem {
		if i == 0 {
			calls++
		}
		if calls == 2 { // the second run fails completely
			return batchItem{ExternalID: id, Error: "failed to check message"}
		}
		return batchItem{ExternalID: id, Verdict: "safe"}
	})
	defer srv.Close()

	runs := measureBatches(srv.Client(), srv.URL, "token", 3)
	if len(runs) != 3 {
		t.Fatalf("want 3 runs, got %d", len(runs))
	}
	if !runs[0].ok() || runs[1].ok() || !runs[2].ok() {
		t.Fatalf("want ok, failed, ok; got %+v", runs)
	}
}

func TestCheckOnceRejectsMissingVerdict(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte(`{"verdict":""}`))
	}))
	defer srv.Close()

	if _, err := checkOnce(srv.Client(), srv.URL, "token", "text"); err == nil {
		t.Fatal("HTTP 200 without a verdict must be an error")
	}
}

func TestPercentileNearestRank(t *testing.T) {
	sorted := make([]time.Duration, 100)
	for i := range sorted {
		sorted[i] = time.Duration(i+1) * time.Millisecond
	}
	for p, want := range map[int]time.Duration{50: 50 * time.Millisecond, 95: 95 * time.Millisecond, 99: 99 * time.Millisecond} {
		if got := percentile(sorted, p); got != want {
			t.Errorf("p%d: want %s, got %s", p, want, got)
		}
	}
	if got := percentile([]time.Duration{7 * time.Millisecond}, 95); got != 7*time.Millisecond {
		t.Errorf("single value: got %s", got)
	}
}
