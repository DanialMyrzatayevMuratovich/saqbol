package admin

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

// Bad metrics are answered before the database is touched: the handler here
// has no store at all, so reaching the store would panic instead of answering.
func TestCreateModelVersionRejectsInvalidMetricsJSON(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	NewHandler(nil).Register(router)

	for _, metrics := range []string{`{"f1": 0.9`, `not json`, `{"f1": NaN}`} {
		body, _ := json.Marshal(map[string]string{"name": "baseline-v2", "metrics": metrics})
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(http.MethodPost, "/admin/model-versions", strings.NewReader(string(body)))
		request.Header.Set("Content-Type", "application/json")
		router.ServeHTTP(recorder, request)

		if recorder.Code != http.StatusBadRequest {
			t.Fatalf("metrics %q: status %d, want 400", metrics, recorder.Code)
		}
		var answer map[string]string
		if err := json.Unmarshal(recorder.Body.Bytes(), &answer); err != nil || answer["error"] == "" {
			t.Fatalf("metrics %q: want an error message, got %s", metrics, recorder.Body.String())
		}
	}
}

func TestValidMetrics(t *testing.T) {
	cases := map[string]bool{
		``:                          true,
		`{}`:                        true,
		`{"f1": 0.91, "recall": 1}`: true,
		`[1, 2]`:                    false,
		`"text"`:                    false,
		`{"f1": 0.9`:                false,
		`not json`:                  false,
	}
	for metrics, want := range cases {
		if got := validMetrics(metrics); got != want {
			t.Errorf("validMetrics(%q) = %v, want %v", metrics, got, want)
		}
	}
}
