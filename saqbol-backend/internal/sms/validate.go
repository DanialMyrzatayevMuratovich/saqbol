package sms

import (
	"errors"
	"strings"

	"github.com/saqbol/backend/internal/input"
)

// Problems with a message that the client has to fix: a single check answers
// 400 with the text, a batch reports it for that message only.
var (
	errEmptyText    = errors.New("text must not be empty")
	errNULCharacter = errors.New("text and source_number must not contain NUL characters")
)

// validate checks what the binding tags cannot: a text of only whitespace has
// nothing to classify, and PostgreSQL cannot store a NUL character.
func validate(text, sourceNumber string) error {
	if strings.TrimSpace(text) == "" {
		return errEmptyText
	}
	if !input.Storable(text, sourceNumber) {
		return errNULCharacter
	}
	return nil
}

func isInputError(err error) bool {
	return errors.Is(err, errEmptyText) || errors.Is(err, errNULCharacter)
}
