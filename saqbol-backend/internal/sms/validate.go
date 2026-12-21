package sms

import (
	"errors"
	"strings"
)

// A problem with a message that the client has to fix: a single check answers
// 400 with the text, a batch reports it for that message only.
var errEmptyText = errors.New("text must not be empty")

// validate checks what the binding tags cannot: a text of only whitespace has
// nothing to classify.
func validate(text string) error {
	if strings.TrimSpace(text) == "" {
		return errEmptyText
	}
	return nil
}

func isInputError(err error) bool {
	return errors.Is(err, errEmptyText)
}
