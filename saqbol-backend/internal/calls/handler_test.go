package calls

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
)

// A transcript with nothing to classify or with a NUL character is refused
// before the classifier and the store are used: the service here has neither.
// Recovery turns a nil-classifier panic into a 500, so a transcript that gets
// that far fails the test instead of crashing it.
func TestAnalyzeRejectsBadTranscriptWith400(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(gin.Recovery())
	NewHandler(NewService(nil, nil, 0.8), nil).RegisterHTTP(router)

	for name, transcript := range map[string]string{
		"spaces only":     "   ",
		"line breaks":     "\n\n\t",
		"NUL in the text": "назовите код\x00из смс",
	} {
		t.Run(name, func(t *testing.T) {
			body, _ := json.Marshal(map[string]string{"transcript": transcript})
			recorder := httptest.NewRecorder()
			router.ServeHTTP(recorder, httptest.NewRequest(http.MethodPost, "/call/analyze", bytes.NewReader(body)))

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
