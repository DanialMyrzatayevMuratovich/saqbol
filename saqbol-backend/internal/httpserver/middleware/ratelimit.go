package middleware

import (
	"context"
	"fmt"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"

	"github.com/saqbol/backend/internal/httpx"
)

// redisTimeout bounds every Redis call the limiter makes. A local Redis answers in about
// a millisecond. Without this bound, go-redis falls back to its defaults (5 s dial, 3 s read,
// 3 retries), so with Redis down every request waited 5–16 s before the limiter gave up.
const redisTimeout = 50 * time.Millisecond

func RateLimit(client *redis.Client, perMinute int) gin.HandlerFunc {
	return rateLimit(client, perMinute, redisTimeout)
}

func rateLimit(client *redis.Client, perMinute int, timeout time.Duration) gin.HandlerFunc {
	window := time.Minute

	return func(c *gin.Context) {
		if perMinute <= 0 {
			c.Next()
			return
		}

		identity := httpx.UserID(c)
		if identity == "" {
			identity = c.ClientIP()
		}

		minute := time.Now().Unix() / 60
		key := fmt.Sprintf("ratelimit:%s:%d", identity, minute)

		// One deadline for both calls. go-redis stops retrying once the context expires.
		ctx, cancel := context.WithTimeout(c.Request.Context(), timeout)
		defer cancel()

		count, err := client.Incr(ctx, key).Result()
		if err != nil {
			// Fail open: an unavailable Redis must not block SMS checks.
			c.Next()
			return
		}
		if count == 1 {
			client.Expire(ctx, key, window)
		}

		if count > int64(perMinute) {
			httpx.Error(c, http.StatusTooManyRequests, "rate limit exceeded")
			return
		}

		c.Next()
	}
}
