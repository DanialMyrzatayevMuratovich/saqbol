package sms

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
)

// newTestRouter serves the handler with a service that has no classifier and
// no store: the messages below must be refused before either is used.
// Recovery turns a nil-classifier panic into a 500, so a message that gets
// that far fails the test instead of crashing it.
func newTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(gin.Recovery())
	NewHandler(NewService(nil, nil)).Register(router)
	return router
}

func post(router *gin.Engine, path string, body any) *httptest.ResponseRecorder {
	encoded, _ := json.Marshal(body)
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, httptest.NewRequest(http.MethodPost, path, bytes.NewReader(encoded)))
	return recorder
}

func TestCheckRejectsBadTextWith400(t *testing.T) {
	router := newTestRouter()
	cases := map[string]map[string]string{
		"spaces only":          {"text": "   "},
		"other whitespace":     {"text": " \t\n\u00a0"},
		"NUL in the text":      {"text": "назовите код\x00из смс"},
		"NUL in the sender":    {"text": "Привет", "source_number": "+7701\x00"},
		"NUL only":             {"text": "\x00"},
		"spaces around a NUL":  {"text": "  \x00  "},
		"spaces with a sender": {"text": "  ", "source_number": "+77015550111"},
	}
	for name, body := range cases {
		t.Run(name, func(t *testing.T) {
			recorder := post(router, "/sms/check", body)
			if recorder.Code != http.StatusBadRequest {
				t.Fatalf("status %d, want 400: %s", recorder.Code, recorder.Body.String())
			}
			var response map[string]string
			if err := json.Unmarshal(recorder.Body.Bytes(), &response); err != nil || response["error"] == "" {
				t.Fatalf("want a JSON error, got %q", recorder.Body.String())
			}
		})
	}
}

// One bad message gets an error for its item; it does not fail the batch.
func TestBatchReportsBadMessagesPerItem(t *testing.T) {
	router := newTestRouter()
	recorder := post(router, "/sms/check/batch", map[string]any{
		"messages": []map[string]string{
			{"external_id": "1", "text": "   "},
			{"external_id": "2", "text": ""},
			{"external_id": "3"},
			{"external_id": "4", "text": "код\x00из смс"},
			{"external_id": "5", "text": "Привет", "source_number": "\x00"},
		},
	})
	if recorder.Code != http.StatusOK {
		t.Fatalf("status %d, want 200: %s", recorder.Code, recorder.Body.String())
	}

	var response BatchCheckResponse
	if err := json.Unmarshal(recorder.Body.Bytes(), &response); err != nil {
		t.Fatalf("decode: %v", err)
	}
	if len(response.Results) != 5 {
		t.Fatalf("want 5 results, got %+v", response.Results)
	}
	for i, result := range response.Results {
		if result.ExternalID != string(rune('1'+i)) || result.Error == "" || result.Verdict != "" {
			t.Fatalf("result %d: want an error for item %d and no verdict, got %+v", i, i+1, result)
		}
	}
}
