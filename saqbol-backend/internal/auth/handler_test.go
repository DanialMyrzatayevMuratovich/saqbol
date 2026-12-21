package auth

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

// Bad input is answered with 400 before the service touches its user store:
// the service here has none. Recovery turns a nil-store panic into a 500, so a
// request that gets that far fails the test instead of crashing it.
func TestAuthRejectsBadInputWith400(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(gin.Recovery())
	NewHandler(NewService(nil, nil, nil, 0, 0)).Register(router)

	register := func(phone, password, name, locale string) map[string]string {
		return map[string]string{"phone": phone, "password": password, "name": name, "locale": locale}
	}
	cases := []struct {
		name string
		path string
		body map[string]string
	}{
		{"phone is any text", "/auth/register", register("hello", "secret123", "", "")},
		{"phone of 600 digits", "/auth/register", register(strings.Repeat("7", 600), "secret123", "", "")},
		{"phone outside +7", "/auth/register", register("+15551234567", "secret123", "", "")},
		{"phone too short", "/auth/register", register("+7700000123", "secret123", "", "")},
		{"password of 73 bytes", "/auth/register", register("+77000000001", strings.Repeat("a", 73), "", "")},
		{"password of 37 Cyrillic letters (74 bytes)", "/auth/register", register("+77000000001", strings.Repeat("я", 37), "", "")},
		{"password of spaces only", "/auth/register", register("+77000000001", "        ", "", "")},
		{"name of 5000 characters", "/auth/register", register("+77000000001", "secret123", strings.Repeat("a", 5000), "")},
		{"name with a NUL character", "/auth/register", register("+77000000001", "secret123", "a\x00b", "")},
		{"unknown locale", "/auth/register", register("+77000000001", "secret123", "", strings.Repeat("x", 600))},
		{"login phone is any text", "/auth/login", map[string]string{"phone": "hello", "password": "secret123"}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			body, err := json.Marshal(tc.body)
			if err != nil {
				t.Fatal(err)
			}
			recorder := httptest.NewRecorder()
			router.ServeHTTP(recorder, httptest.NewRequest(http.MethodPost, tc.path, bytes.NewReader(body)))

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
