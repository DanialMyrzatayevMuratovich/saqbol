import re
import unicodedata

LATIN_TO_CYRILLIC = str.maketrans(
    {
        "a": "а", "c": "с", "e": "е", "h": "һ", "i": "і", "k": "к", "m": "м",
        "o": "о", "p": "р", "t": "т", "x": "х", "y": "у",
        "A": "А", "B": "В", "C": "С", "E": "Е", "H": "Н", "I": "І", "K": "К",
        "M": "М", "O": "О", "P": "Р", "T": "Т", "X": "Х", "Y": "У",
        "0": "о", "3": "з",
    }
)

INVISIBLE = {"\u00ad", "\u200b", "\u200c", "\u200d", "\u2060", "\ufeff"}

WORD = re.compile(r"[^\W_]+")
LATIN = re.compile(r"[A-Za-z]")
CYRILLIC = re.compile(r"[\u0400-\u04ff]")
SPACED_LETTERS = re.compile(r"(?<![^\W\d_])[^\W\d_](?:[ .\-*][^\W\d_]){2,}(?![^\W\d_])")


class NormalizedText:
    """Text for the classifier that still knows where each character came from.

    The app highlights triggers in the message the user sees, so a trigger found
    in the normalised text has to be returned in its original spelling.
    """

    def __init__(self, original: str, chars: list[str], positions: list[int]):
        self.original = original
        self.text = "".join(chars)
        self._positions = positions
        self._lowered = self.text.lower()

    @property
    def changed(self) -> bool:
        return self.text != self.original

    def original_spelling(self, fragment: str) -> str:
        start = self._lowered.find(fragment.lower())
        if start < 0 or not fragment:
            return fragment
        first = self._positions[start]
        last = self._positions[start + len(fragment) - 1]
        return self.original[first : last + 1]


def normalize(text: str) -> NormalizedText:
    chars: list[str] = []
    positions: list[int] = []
    for index, char in enumerate(text):
        if char in INVISIBLE:
            continue
        folded = unicodedata.normalize("NFKC", char)
        chars.append(folded if len(folded) == 1 else char)
        positions.append(index)

    chars, positions = _join_spaced_letters(chars, positions)
    _restore_cyrillic(chars)
    return NormalizedText(text, chars, positions)


def _join_spaced_letters(chars: list[str], positions: list[int]) -> tuple[list[str], list[int]]:
    text = "".join(chars)
    drop: set[int] = set()
    for match in SPACED_LETTERS.finditer(text):
        if not CYRILLIC.search(match.group()):
            continue
        drop.update(range(match.start() + 1, match.end(), 2))
    if not drop:
        return chars, positions
    kept = [i for i in range(len(chars)) if i not in drop]
    return [chars[i] for i in kept], [positions[i] for i in kept]


def _restore_cyrillic(chars: list[str]) -> None:
    for match in WORD.finditer("".join(chars)):
        word = match.group()
        if not CYRILLIC.search(word) or _has_real_latin(word):
            continue
        restored = word.translate(LATIN_TO_CYRILLIC)
        if word[0].isdigit() or word[-1].isdigit():
            restored = _keep_outer_digits(word, restored)
        chars[match.start() : match.end()] = restored


def _has_real_latin(word: str) -> bool:
    """`Kaspiге` is a brand with a Kazakh ending, `кapта` is a disguised word."""
    return any(ord(letter) not in LATIN_TO_CYRILLIC for letter in LATIN.findall(word))


def _keep_outer_digits(word: str, restored: str) -> str:
    start = len(word) - len(word.lstrip("0123456789"))
    end = len(word.rstrip("0123456789"))
    return word[:start] + restored[start:end] + word[end:]
