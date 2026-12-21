package config

import (
	"fmt"
	"testing"
)

func setRequired(t *testing.T) {
	t.Helper()
	t.Setenv("DATABASE_URL", "postgres://localhost/saqbol")
	t.Setenv("REDIS_URL", "redis://localhost:6379/0")
	t.Setenv("JWT_ACCESS_SECRET", "access")
	t.Setenv("JWT_REFRESH_SECRET", "refresh")
}

// ADMIN_PHONES is compared with stored phones, which are normalised, so an
// admin written as 8 700 ... must still be promoted.
func TestAdminPhonesAreNormalised(t *testing.T) {
	setRequired(t)
	t.Setenv("ADMIN_PHONES", "8 (700) 000-00-01, +7 700 000 00 02,77000000003")

	cfg, err := Load()
	if err != nil {
		t.Fatalf("load: %v", err)
	}
	want := "[+77000000001 +77000000002 +77000000003]"
	if got := fmt.Sprint(cfg.AdminPhones); got != want {
		t.Fatalf("AdminPhones = %s, want %s", got, want)
	}
}

func TestAdminPhonesRejectsANonPhone(t *testing.T) {
	setRequired(t)
	t.Setenv("ADMIN_PHONES", "+77000000001,admin")

	if _, err := Load(); err == nil {
		t.Fatal("expected an error for an ADMIN_PHONES entry that is not a phone number")
	}
}
