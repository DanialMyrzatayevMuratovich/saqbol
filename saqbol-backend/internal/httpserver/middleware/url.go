package middleware

import (
	"net/http"
	"net/url"

	"github.com/gin-gonic/gin"

	"github.com/saqbol/backend/internal/httpx"
	"github.com/saqbol/backend/internal/input"
)

// ValidURL answers 400 when the path or a query parameter is not text
// PostgreSQL can take: a NUL character (%00) or invalid UTF-8 (%FF). Values
// such as the number in /numbers/:number/risk or ?channel= go into SQL
// queries, which would fail and come back as a 500.
func ValidURL() gin.HandlerFunc {
	return func(c *gin.Context) {
		if !input.Storable(c.Request.URL.Path) || !storableQuery(c.Request.URL.Query()) {
			httpx.Error(c, http.StatusBadRequest, "the URL must not contain NUL characters or invalid UTF-8")
			return
		}
		c.Next()
	}
}

func storableQuery(query url.Values) bool {
	for key, values := range query {
		if !input.Storable(key) || !input.Storable(values...) {
			return false
		}
	}
	return true
}
