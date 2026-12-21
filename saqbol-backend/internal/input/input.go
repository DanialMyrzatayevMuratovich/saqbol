// Package input checks and normalises client input that several handlers
// share.
package input

import (
	"strings"
	"unicode"
	"unicode/utf8"
)

// NormalizePhone returns a Kazakhstan phone number in the one form the backend
// stores and compares, +7XXXXXXXXXX. It accepts +7, 8 or 7 followed by ten
// digits, with spaces, dashes or parentheses anywhere, so "+7 (700) 000-12-34"
// and "87000001234" are the same number. Anything else is not a phone number
// and ok is false.
func NormalizePhone(raw string) (phone string, ok bool) {
	compact := strings.Map(func(r rune) rune {
		if unicode.IsSpace(r) || r == '-' || r == '(' || r == ')' {
			return -1
		}
		return r
	}, raw)

	var national string
	switch {
	case strings.HasPrefix(compact, "+7"):
		national = compact[2:]
	case strings.HasPrefix(compact, "8"), strings.HasPrefix(compact, "7"):
		national = compact[1:]
	default:
		return "", false
	}
	if len(national) != 10 {
		return "", false
	}
	for i := 0; i < len(national); i++ {
		if national[i] < '0' || national[i] > '9' {
			return "", false
		}
	}
	return "+7" + national, true
}

// Storable reports whether every value is text PostgreSQL can store and
// compare: valid UTF-8 without NUL characters. Anything else fails inside the
// database and would come back as a 500. JSON decoding already replaces
// invalid UTF-8, but a NUL still arrives as \u0000, and URL parameters can
// carry any byte.
func Storable(values ...string) bool {
	for _, value := range values {
		if !utf8.ValidString(value) || strings.ContainsRune(value, 0) {
			return false
		}
	}
	return true
}
