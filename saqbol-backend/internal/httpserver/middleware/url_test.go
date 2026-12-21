package middleware

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestValidURLRejectsNULAndInvalidUTF8(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(ValidURL())
	router.GET("/numbers/:number/risk", func(c *gin.Context) { c.Status(http.StatusOK) })

	for target, want := range map[string]int{
		"/numbers/+77015550111/risk":                   http.StatusOK,
		"/numbers/%D0%9A%D0%B0%D1%81%D0%BF%D0%B8/risk": http.StatusOK,
		"/numbers/1/risk?channel=sms":                  http.StatusOK,
		"/numbers/%00/risk":                            http.StatusBadRequest,
		"/numbers/77%0001/risk":                        http.StatusBadRequest,
		"/numbers/%FF/risk":                            http.StatusBadRequest,
		"/numbers/1/risk?channel=%00":                  http.StatusBadRequest,
		"/numbers/1/risk?channel=%FF":                  http.StatusBadRequest,
		"/numbers/1/risk?%00=sms":                      http.StatusBadRequest,
	} {
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, httptest.NewRequest(http.MethodGet, target, nil))
		if recorder.Code != want {
			t.Errorf("GET %s: status %d, want %d", target, recorder.Code, want)
		}
	}
}
