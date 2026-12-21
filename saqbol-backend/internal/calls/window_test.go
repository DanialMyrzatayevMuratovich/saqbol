package calls

import (
	"strings"
	"testing"
	"unicode/utf8"
)

func TestWindowKeepsShortTranscript(t *testing.T) {
	text := "Алло, это служба безопасности банка"
	if got := window(text, DefaultWindowRunes); got != text {
		t.Fatalf("window cut a short transcript: %q", got)
	}
}

// The window counts characters, not bytes: a Cyrillic letter is two bytes and
// must never be split.
func TestWindowKeepsTheLastCharacters(t *testing.T) {
	text := strings.Repeat("а", 300) + strings.Repeat("б", 250)
	got := window(text, 250)
	if got != strings.Repeat("б", 250) {
		t.Fatalf("want the last 250 characters, got %d characters starting %q", utf8.RuneCountInString(got), got[:10])
	}
	if !utf8.ValidString(got) {
		t.Fatal("window split a multi-byte character")
	}
}

// The reason for the wider window: a scam call says who it is at the start and
// asks for the code a minute or two later. Both cues must be classified together.
func TestDefaultWindowKeepsEarlierCuesOfTheCall(t *testing.T) {
	opening := "здравствуйте, вас беспокоит служба безопасности банка. "
	talk := strings.Repeat("по вашей карте идёт подозрительная операция, оставайтесь на линии. ", 22) // ~1,500 characters
	request := "назовите код из смс, чтобы мы отменили перевод"
	got := window(opening+talk+request, DefaultWindowRunes)
	if !strings.Contains(got, "служба безопасности") || !strings.Contains(got, "код из смс") {
		t.Fatalf("default window (%d characters) lost a cue of the call", DefaultWindowRunes)
	}
}

func TestWithWindowBounds(t *testing.T) {
	cases := []struct{ set, want int }{
		{0, DefaultWindowRunes},
		{-5, DefaultWindowRunes},
		{50, minWindowRunes},
		{1500, 1500},
		{100000, maxWindowRunes},
	}
	for _, tc := range cases {
		h := NewHandler(nil, nil).WithWindow(tc.set)
		if h.windowRunes != tc.want {
			t.Errorf("WithWindow(%d) = %d, want %d", tc.set, h.windowRunes, tc.want)
		}
	}
	if NewHandler(nil, nil).windowRunes != DefaultWindowRunes {
		t.Error("a new handler must use the default window")
	}
}
