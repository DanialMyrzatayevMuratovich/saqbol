package cache

import (
	"context"

	"github.com/redis/go-redis/v9"
)

// NewClient builds a client from a redis:// URL without connecting.
//
// ContextTimeoutEnabled makes go-redis honour the caller's context deadline. Without it,
// go-redis ignores the deadline for socket I/O and waits for its own read timeout (3 s)
// and retries, so a per-request timeout such as the rate limiter's has no effect.
func NewClient(redisURL string) (*redis.Client, error) {
	options, err := redis.ParseURL(redisURL)
	if err != nil {
		return nil, err
	}
	options.ContextTimeoutEnabled = true
	return redis.NewClient(options), nil
}

func Connect(ctx context.Context, redisURL string) (*redis.Client, error) {
	client, err := NewClient(redisURL)
	if err != nil {
		return nil, err
	}
	if err := client.Ping(ctx).Err(); err != nil {
		client.Close()
		return nil, err
	}
	return client, nil
}
