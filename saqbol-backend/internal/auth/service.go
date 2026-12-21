package auth

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/redis/go-redis/v9"
	"golang.org/x/crypto/bcrypt"

	"github.com/saqbol/backend/internal/input"
	"github.com/saqbol/backend/internal/store"
)

var (
	ErrPhoneTaken         = errors.New("phone already registered")
	ErrInvalidCredentials = errors.New("invalid phone or password")
	ErrSessionExpired     = errors.New("refresh session expired")

	// Input the client has to correct; the handler answers 400 with the text.
	ErrInvalidPhone    = errors.New("phone must be a Kazakhstan number: +7, 8 or 7 and 10 digits")
	ErrInvalidPassword = errors.New("password must be at most 72 bytes and not only spaces")
	ErrInvalidName     = errors.New("name must not contain NUL characters")
)

// maxPasswordBytes is the bcrypt limit: longer passwords are refused, not cut.
// A Cyrillic letter takes 2 bytes, so this is 36 Cyrillic letters.
const maxPasswordBytes = 72

type Service struct {
	users      *store.UserRepo
	redis      *redis.Client
	tokens     *TokenManager
	accessTTL  time.Duration
	refreshTTL time.Duration
}

func NewService(users *store.UserRepo, redisClient *redis.Client, tokens *TokenManager, accessTTL, refreshTTL time.Duration) *Service {
	return &Service{
		users:      users,
		redis:      redisClient,
		tokens:     tokens,
		accessTTL:  accessTTL,
		refreshTTL: refreshTTL,
	}
}

// Register creates an account. The phone is stored as +7XXXXXXXXXX, so
// "+7 700 ...", "8700..." and "7700..." are one account, not three.
func (s *Service) Register(ctx context.Context, req RegisterRequest) (TokenResponse, error) {
	phone, ok := input.NormalizePhone(req.Phone)
	if !ok {
		return TokenResponse{}, ErrInvalidPhone
	}
	if len(req.Password) > maxPasswordBytes || strings.TrimSpace(req.Password) == "" {
		return TokenResponse{}, ErrInvalidPassword
	}
	if !input.Storable(req.Name) {
		return TokenResponse{}, ErrInvalidName
	}

	exists, err := s.users.ExistsByPhone(ctx, phone)
	if err != nil {
		return TokenResponse{}, err
	}
	if exists {
		return TokenResponse{}, ErrPhoneTaken
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		return TokenResponse{}, err
	}

	locale := req.Locale
	if locale == "" {
		locale = "ru"
	}

	user, err := s.users.Create(ctx, phone, req.Name, locale, string(hash))
	if err != nil {
		return TokenResponse{}, err
	}

	return s.issueTokens(ctx, user.ID, user.Role)
}

// Login accepts the phone in any form Register does.
func (s *Service) Login(ctx context.Context, req LoginRequest) (TokenResponse, error) {
	phone, ok := input.NormalizePhone(req.Phone)
	if !ok {
		return TokenResponse{}, ErrInvalidPhone
	}

	user, err := s.users.GetByPhone(ctx, phone)
	if errors.Is(err, store.ErrNotFound) {
		return TokenResponse{}, ErrInvalidCredentials
	}
	if err != nil {
		return TokenResponse{}, err
	}

	if bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(req.Password)) != nil {
		return TokenResponse{}, ErrInvalidCredentials
	}

	return s.issueTokens(ctx, user.ID, user.Role)
}

func (s *Service) Refresh(ctx context.Context, req RefreshRequest) (TokenResponse, error) {
	claims, err := s.tokens.ParseRefresh(req.RefreshToken)
	if err != nil {
		return TokenResponse{}, ErrInvalidToken
	}

	key := sessionKey(claims.ID)
	storedUserID, err := s.redis.Get(ctx, key).Result()
	if errors.Is(err, redis.Nil) || storedUserID != claims.UserID {
		return TokenResponse{}, ErrSessionExpired
	}
	if err != nil {
		return TokenResponse{}, err
	}

	if err := s.redis.Del(ctx, key).Err(); err != nil {
		return TokenResponse{}, err
	}

	role, err := s.users.GetRole(ctx, claims.UserID)
	if err != nil {
		return TokenResponse{}, err
	}

	return s.issueTokens(ctx, claims.UserID, role)
}

func (s *Service) issueTokens(ctx context.Context, userID, role string) (TokenResponse, error) {
	accessToken, err := s.tokens.GenerateAccess(userID, role)
	if err != nil {
		return TokenResponse{}, err
	}

	refreshToken, jti, err := s.tokens.GenerateRefresh(userID)
	if err != nil {
		return TokenResponse{}, err
	}

	if err := s.redis.Set(ctx, sessionKey(jti), userID, s.refreshTTL).Err(); err != nil {
		return TokenResponse{}, err
	}

	return TokenResponse{
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
		ExpiresIn:    int(s.accessTTL.Seconds()),
	}, nil
}

func sessionKey(jti string) string {
	return "refresh:" + jti
}
