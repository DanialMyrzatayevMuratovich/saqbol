package middleware

import (
	"net"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"

	"github.com/saqbol/backend/internal/cache"
)

// hangingRedis accepts TCP connections and never answers, like a Redis that has hung or
// sits behind an unresponsive proxy. It returns the address; the listener closes at cleanup.
func hangingRedis(t *testing.T) string {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("listen: %v", err)
	}
	var conns []net.Conn
	done := make(chan struct{})
	go func() {
		defer close(done)
		for {
			conn, err := ln.Accept()
			if err != nil {
				return
			}
			conns = append(conns, conn) // keep it open, never reply
		}
	}()
	t.Cleanup(func() {
		ln.Close()
		<-done
		for _, c := range conns {
			c.Close()
		}
	})
	return ln.Addr().String()
}

func productionClient(t *testing.T, addr string) *redis.Client {
	t.Helper()
	client, err := cache.NewClient("redis://" + addr)
	if err != nil {
		t.Fatalf("client: %v", err)
	}
	t.Cleanup(func() { client.Close() })
	return client
}

func limitedEngine(client *redis.Client, timeout time.Duration) *gin.Engine {
	gin.SetMode(gin.TestMode)
	engine := gin.New()
	engine.Use(rateLimit(client, 60, timeout))
	engine.GET("/ping", func(c *gin.Context) { c.Status(http.StatusOK) })
	return engine
}

func TestRateLimitFailsOpenQuicklyWhenRedisHangs(t *testing.T) {
	// The client is built exactly as in production (cache.NewClient), with go-redis's
	// default 3 s read timeout and retries: the limiter's own deadline must end the wait.
	client := productionClient(t, hangingRedis(t))
	engine := limitedEngine(client, redisTimeout)

	for i := 0; i < 3; i++ {
		start := time.Now()
		rec := httptest.NewRecorder()
		engine.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/ping", nil))
		elapsed := time.Since(start)

		if rec.Code != http.StatusOK {
			t.Fatalf("request %d: status %d, want 200 (fail open)", i, rec.Code)
		}
		if elapsed > 500*time.Millisecond {
			t.Fatalf("request %d took %v; the limiter must give up after about %v", i, elapsed, redisTimeout)
		}
	}
}

func TestRateLimitFailsOpenWhenRedisIsDown(t *testing.T) {
	// A closed port: the connection is refused at once.
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("listen: %v", err)
	}
	addr := ln.Addr().String()
	ln.Close()

	client := productionClient(t, addr)
	engine := limitedEngine(client, redisTimeout)

	start := time.Now()
	rec := httptest.NewRecorder()
	engine.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/ping", nil))
	if rec.Code != http.StatusOK {
		t.Fatalf("status %d, want 200 (fail open)", rec.Code)
	}
	if elapsed := time.Since(start); elapsed > 500*time.Millisecond {
		t.Fatalf("request took %v with Redis down", elapsed)
	}
}

func TestRateLimitDisabled(t *testing.T) {
	// perMinute <= 0 turns the limiter off and never touches Redis.
	gin.SetMode(gin.TestMode)
	engine := gin.New()
	engine.Use(RateLimit(nil, 0))
	engine.GET("/ping", func(c *gin.Context) { c.Status(http.StatusOK) })

	rec := httptest.NewRecorder()
	engine.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/ping", nil))
	if rec.Code != http.StatusOK {
		t.Fatalf("status %d, want 200", rec.Code)
	}
}
