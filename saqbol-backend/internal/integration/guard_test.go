package integration

import "testing"

// These tests parse URLs only; they open no connection and run without
// TEST_DATABASE_URL, so the guard is checked in every go test run.
func TestRequireTestDatabaseChecksTheEffectiveDatabase(t *testing.T) {
	cases := []struct {
		name string
		url  string
		ok   bool
	}{
		{"test database in the path", "postgres://u:p@localhost:5432/saqbol_test?sslmode=disable", true},
		{"test word with a dash", "postgres://u:p@localhost:5432/saqbol-test", true},
		{"test word first", "postgres://u:p@localhost:5432/test_saqbol", true},
		{"dev database in the path", "postgres://u:p@localhost:5432/saqbol?sslmode=disable", false},
		{"test only inside another word", "postgres://u:p@localhost:5432/latest", false},
		{"dbname query overrides a test path", "postgres://u:p@localhost:5432/saqbol_test?dbname=saqbol", false},
		{"database query overrides a test path", "postgres://u:p@localhost:5432/saqbol_test?database=saqbol", false},
		{"dbname query names a test database", "postgres://u:p@localhost:5432/saqbol?dbname=saqbol_test", true},
		{"keyword/value form", "host=localhost user=u dbname=saqbol", false},
		{"keyword/value test database", "host=localhost user=u dbname=saqbol_test", true},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			err := requireTestDatabase(c.url)
			if c.ok && err != nil {
				t.Fatalf("expected %q to be accepted, got %v", c.url, err)
			}
			if !c.ok && err == nil {
				t.Fatalf("expected %q to be refused", c.url)
			}
		})
	}
}
