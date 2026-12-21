package middleware

import (
	"bytes"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

// A call-screening lookup has the caller's number in its path. The log needs
// only which endpoint was called, so it must not keep the number.
func TestLoggerWritesTheRouteNotThePhoneNumber(t *testing.T) {
	var buf bytes.Buffer
	previous := slog.Default()
	slog.SetDefault(slog.New(slog.NewTextHandler(&buf, nil)))
	t.Cleanup(func() { slog.SetDefault(previous) })

	gin.SetMode(gin.TestMode)
	engine := gin.New()
	engine.Use(Logger(), Recover())
	engine.GET("/api/v1/numbers/:number/risk", func(c *gin.Context) { c.Status(http.StatusOK) })
	engine.GET("/api/v1/numbers/:number/panic", func(c *gin.Context) { panic("boom") })

	for _, path := range []string{
		"/api/v1/numbers/+77015550101/risk",
		"/api/v1/numbers/87015550101/panic",
		"/api/v1/unknown/77015550101",
	} {
		engine.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodGet, path, nil))
	}

	logged := buf.String()
	if strings.Contains(logged, "7015550101") {
		t.Fatalf("the log keeps a phone number:\n%s", logged)
	}
	for _, want := range []string{"/api/v1/numbers/:number/risk", "/api/v1/numbers/:number/panic", "unmatched"} {
		if !strings.Contains(logged, want) {
			t.Errorf("the log does not name %q:\n%s", want, logged)
		}
	}
}
