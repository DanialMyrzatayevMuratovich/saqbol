"""Links in a message: where they point and what they pretend to be.

`kaspi.kz` is the bank's own site, `kaspi-kz.top` borrows its name. The rules
treat a borrowed name as phishing. The model does not read raw domains: a link
becomes a token of its kind, followed by the words of the host that are not a
brand or `kz`, so `kz` stops being a word that almost only scams contain.
"""

import re
from dataclasses import dataclass

OFFICIAL = "official"
LOOKALIKE = "lookalike"
SHORTENER = "shortener"
OTHER = "other"

# What the model reads instead of a link of each kind.
TOKENS = {kind: f"link_{kind}" for kind in (OFFICIAL, LOOKALIKE, SHORTENER, OTHER)}

# Registrable domains of organisations whose names scammers borrow. A host is
# official when it is one of them or a subdomain of one (`sms.kaspi.kz`).
# `gov.kz`, `edu.kz` and `mil.kz` are zones that only state bodies and
# educational institutions can register in.
OFFICIAL_DOMAINS = frozenset({
    # banks and brokers
    "kaspi.kz", "halykbank.kz", "homebank.kz", "halykmarket.kz", "jusan.kz", "bcc.kz",
    "homecredit.kz", "forte.kz", "bankffin.kz", "freedombank.kz", "fbroker.kz", "ffin.kz",
    "berekebank.kz", "eubank.kz", "otbasybank.kz", "nationalbank.kz",
    # state services
    "egov.kz", "gov.kz", "edu.kz", "mil.kz", "elicense.kz", "enpf.kz",
    # post, telecom operators
    "post.kz", "telecom.kz", "beeline.kz", "kcell.kz", "activ.kz", "tele2.kz", "altel.kz",
    # marketplaces and classifieds
    "wildberries.kz", "wildberries.ru", "wb.ru", "ozon.kz", "ozon.ru",
    "olx.kz", "kolesa.kz", "krisha.kz",
})

SHORTENERS = frozenset({
    "bit.ly", "tinyurl.com", "clck.ru", "cutt.ly", "is.gd", "goo.su", "t.ly", "rb.gy",
    "shorturl.at", "tiny.cc", "vk.cc", "ow.ly", "u.to", "qps.ru", "s.id", "goo.gl", "t.co",
})

# A host that is not official but has one of these at the start of a word
# (`kaspii.kz`, `halyk-verify.xyz`, `egov-kz.site`) borrows the brand. The price
# of matching typos: a site named after the Caspian (`kaspiy-...`) also counts.
BRANDS = (
    "kaspi", "halyk", "homebank", "jusan", "homecredit", "centercredit", "forte", "freedom",
    "ffin", "bereke", "eubank", "otbasy", "egov", "enpf", "kazpost", "qazpost",
    "kazakhtelecom", "beeline", "kcell", "tele2", "altel", "wildberries", "kolesa", "krisha",
)
# Short brand names count only as a whole word: `wb-kz-prize.shop`, not `webinar.com`.
SHORT_BRANDS = frozenset({"wb", "bcc", "gov", "olx", "activ", "ozon"})

# Top-level domains recognised without `http://` or `www.`. A closed list keeps
# "e.g." or "Mr.Smith" from being read as a link.
TLDS = (
    "kz", "ru", "uz", "kg", "by", "ua", "tj", "am", "az", "ge", "md", "su", "com", "net",
    "org", "info", "biz", "top", "xyz", "site", "online", "shop", "store", "click", "link",
    "icu", "pro", "club", "live", "life", "world", "today", "support", "help", "services",
    "digital", "media", "news", "app", "dev", "tech", "space", "website", "fun", "vip", "win",
    "bid", "loan", "work", "buzz", "me", "io", "co", "cc", "ly", "gd", "gl", "ws", "tk",
    "ml", "ga", "cf", "gq", "uk", "de", "eu", "tr", "cn", "asia", "mobi", "cloud", "host",
    "email", "page", "sbs", "cfd", "cyou", "rest", "bar", "monster", "lol", "quest", "pw", "at",
)

_LABEL = r"[^\W_](?:[\w-]*[^\W_])?"
_LINK = re.compile(
    r"(?<![\w.-])"
    r"(?:"
    rf"(?:https?://|www\.)(?P<explicit>(?:{_LABEL}\.)*{_LABEL})"
    rf"|(?P<bare>(?:{_LABEL}\.)+(?:{'|'.join(sorted(TLDS, key=len, reverse=True))}))"
    # `egov.kz-ке`: a Kazakh ending after a hyphen does not continue the domain.
    r"(?!\w|-[a-z0-9])"
    r")"
    r"(?P<path>[/?#]\S*)?",
    re.IGNORECASE,
)
_TRAILING = ".,;:!?)]}»\"'"
# Parts of a host that say nothing about the site.
_NOT_WORDS = frozenset({"www", "kz", "com", "net", "org", "edu", "co"})

# Cyrillic letters that look like Latin ones, for hosts such as `kаspi.kz`.
# Hosts are lower-cased first, so `в`, `н`, `т` and `м` stand for В, Н, Т and М.
_HOMOGLYPHS = str.maketrans("аеорсухкмтвніјѕһԁ", "aeopcyxkmtbhijshd")


@dataclass(frozen=True)
class Link:
    start: int  # start/end cover the host and the path
    end: int
    host: str  # lower case
    kind: str
    text: str  # the host as written in the message


def find(text: str) -> list[Link]:
    """Every link in the text, with its kind."""
    found = []
    for match in _LINK.finditer(text):
        group = "explicit" if match.group("explicit") else "bare"
        end = match.end()
        while end > match.end(group) and text[end - 1] in _TRAILING:
            end -= 1
        host = match.group(group).lower().rstrip(".")
        found.append(Link(match.start(), end, host, kind_of(host), text[match.start(group) : match.end(group)]))
    return found


def kind_of(host: str) -> str:
    host = host.lower()
    if host.isascii() and _within(host, OFFICIAL_DOMAINS):
        return OFFICIAL
    if host.isascii() and _within(host, SHORTENERS):
        return SHORTENER
    if _borrows_a_name(host.translate(_HOMOGLYPHS)):
        return LOOKALIKE
    return OTHER


def typed_text(text: str) -> str:
    """Lower-cased text with every link replaced by the token of its kind.

    This is the TF-IDF preprocessor, so the model and its explanation see the
    same thing. A look-alike or unknown host also keeps its own words
    (host_words), and an `.apk` at the end of a link is kept as a word.
    """
    lowered = text.lower()
    pieces, cursor = [], 0
    for link in find(lowered):
        pieces.append(lowered[cursor : link.start])
        pieces.append(f" {TOKENS[link.kind]} ")
        if link.kind in (LOOKALIKE, OTHER):
            pieces.append(" ".join(host_words(link.host)) + " ")
        if lowered[link.start : link.end].endswith(".apk"):
            pieces.append("apk ")
        cursor = link.end
    pieces.append(lowered[cursor:])
    return "".join(pieces)


def host_words(host: str) -> list[str]:
    """Words of a host without brand names, `kz`, `www` and generic zones.

    `halyk-verify.xyz` -> ["verify", "xyz"], `kaspi.kz.secure-login.cc` ->
    ["secure", "login", "cc"]. Dropping every word of a link raised the model's
    score for any message without evidence; keeping a brand or `kz` would make
    the model trust or distrust every site that uses it.
    """
    words = [word for label in host.translate(_HOMOGLYPHS).split(".") for word in label.split("-")]
    return [
        word for word in words
        if word and not word.isdigit() and word not in _NOT_WORDS
        and word not in SHORT_BRANDS and not word.startswith(BRANDS)
    ]


def _within(host: str, domains: frozenset[str]) -> bool:
    labels = host.split(".")
    return any(".".join(labels[i:]) in domains for i in range(len(labels) - 1))


def _borrows_a_name(host: str) -> bool:
    labels = host.split(".")
    words = [word for label in labels for word in label.split("-")]
    if any(word in SHORT_BRANDS or word.startswith(BRANDS) for word in words):
        return True
    # A `kz` that is not the top-level domain: `bonus-kz.click`, `halykbank.kz.verify.top`.
    # A leading `kz.` label is a regional subdomain (`kz.example.com`) and is left alone.
    if labels[-1] != "kz":
        inner = labels[1:-1] if labels[0] == "kz" else labels[:-1]
        return "kz" in (word for label in inner for word in label.split("-"))
    return False
