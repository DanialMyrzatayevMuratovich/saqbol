package integration

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"strings"
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"
)

// BUG-06: "+7705..." and "8705..." created two accounts. Every spelling of a
// Kazakhstan number is now one account, stored as +7XXXXXXXXXX.
func TestPhoneIsNormalisedOnRegisterAndLogin(t *testing.T) {
	a := newAPI(t, 0)
	a.expect(a.call("POST", "/api/v1/auth/register", "", map[string]string{
		"phone": "8 (700) 000-12-34", "password": "secret123",
	}), http.StatusCreated)

	for _, phone := range []string{"+77000001234", "87000001234", "77000001234", "+7 700 000 12 34"} {
		a.expect(a.call("POST", "/api/v1/auth/register", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusConflict)
		a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusOK)
	}
	expectUserPhones(t, "+77000001234")
}

// BUG-04: any text was accepted as a phone, even 600 characters of it.
func TestRegisterRejectsAPhoneThatIsNotANumber(t *testing.T) {
	a := newAPI(t, 0)
	for _, phone := range []string{"hello", strings.Repeat("7", 600), "+1 555 123 4567", "+7700000123", "+7 700 000 12 3x"} {
		a.expect(a.call("POST", "/api/v1/auth/register", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusBadRequest)
	}
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": "hello", "password": "secret123"}), http.StatusBadRequest)
	expectUserPhones(t)
}

// BUG-04 and BUG-07: a 5000-character name was stored, and a password over
// bcrypt's 72 bytes was a 500.
func TestRegisterChecksPasswordAndName(t *testing.T) {
	a := newAPI(t, 0)
	register := func(password, name string) response {
		return a.call("POST", "/api/v1/auth/register", "", map[string]string{"phone": "+77000000501", "password": password, "name": name})
	}

	for _, password := range []string{strings.Repeat("a", 73), strings.Repeat("я", 37), "        "} {
		a.expect(register(password, ""), http.StatusBadRequest)
	}
	for _, name := range []string{strings.Repeat("a", 101), strings.Repeat("б", 5000)} {
		a.expect(register("secret123", name), http.StatusBadRequest)
	}
	expectUserPhones(t)

	// The limits themselves are accepted: 36 Cyrillic letters are 72 bytes.
	longest := strings.Repeat("я", 36)
	a.expect(register(longest, strings.Repeat("б", 100)), http.StatusCreated)
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": "+77000000501", "password": longest}), http.StatusOK)
}

// Migration 0005 rewrites phones stored before normalisation, so their owners
// can still log in. A phone whose +7 form is already taken is left as it is.
func TestPhoneMigrationNormalisesStoredPhones(t *testing.T) {
	a := newAPI(t, 0)
	ctx := context.Background()
	hash, err := bcrypt.GenerateFromPassword([]byte("secret123"), bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Now()
	for i, phone := range []string{
		"8 (700) 000-06-01", // rewritten
		"+7 700 000 06 02",  // rewritten
		"+77000000603",      // already normalised
		"87000000603",       // its +7 form is taken: left as it is
		"87000000604",       // the older of two spellings: rewritten
		"8 700 000 06 04",   // the newer one: left as it is
		"admin",             // not a phone: left as it is
	} {
		if _, err := pool.Exec(ctx, `INSERT INTO users (phone, password_hash, created_at) VALUES ($1, $2, $3)`,
			phone, string(hash), now.Add(time.Duration(i)*time.Minute)); err != nil {
			t.Fatalf("insert %q: %v", phone, err)
		}
	}

	migration, err := os.ReadFile("../store/migrations/0005_normalise_phones.up.sql")
	if err != nil {
		t.Fatal(err)
	}
	for run := 0; run < 2; run++ { // running it again changes nothing
		if _, err := pool.Exec(ctx, string(migration)); err != nil {
			t.Fatalf("migration: %v", err)
		}
	}

	expectUserPhones(t, "+77000000601", "+77000000602", "+77000000603", "87000000603", "+77000000604", "8 700 000 06 04", "admin")
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": "8 700 000 06 01", "password": "secret123"}), http.StatusOK)
}

// expectUserPhones checks the stored phones, in the order users were created.
func expectUserPhones(t *testing.T, want ...string) {
	t.Helper()
	var phones []string
	if err := pool.QueryRow(context.Background(),
		`SELECT COALESCE(array_agg(phone ORDER BY created_at), '{}') FROM users`).Scan(&phones); err != nil {
		t.Fatal(err)
	}
	if fmt.Sprintf("%q", phones) != fmt.Sprintf("%q", want) {
		t.Fatalf("expected stored phones %q, got %q", want, phones)
	}
}
