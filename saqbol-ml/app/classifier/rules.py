import re
from dataclasses import dataclass, field

from . import links

SAFE_ADVICE = "Сообщение выглядит безопасным, но всегда сверяйте отправителя."
# For a scam or suspicious verdict that came from the model alone, with no rule
# to name the category.
OTHER_ADVICE = "Сообщение выглядит подозрительно. Не переходите по ссылкам, не сообщайте коды и не переводите деньги."

# Evidence a category can collect:
#   triggers   phrases found anywhere in the lower-cased message, weight 1;
#   patterns   regular expressions, weight 1;
#   decisive   regular expressions for signals with no ordinary use in an SMS,
#              weight 2: enough for a scam verdict on their own (score(2) > 0.8);
#   links      kinds of links (links.py) that are decisive signals;
#   context    phrases that only add weight to a category that already has
#              evidence: "не звони" is harmless until somebody asks for money.
DECISIVE = 2


def _compile(*patterns: str) -> list[re.Pattern]:
    return [re.compile(pattern) for pattern in patterns]


# "Reply 1 and the link becomes active": a reply makes the phone trust the
# sender and open its links. Only the request together with the link wording
# counts, so a survey ("ответьте 1 — да") or a webinar link stays clean.
_REPLY = r"(?:ответьте|отправьте|напишите|пришлите|reply|send|text|жауап\s+(?:беріңіз|беріп|жазыңыз|қайтарыңыз)|жіберіңіз)"
_ANSWER = r"[«\"'(]?(?:1|y|yes|да|иә)[»\"')]?(?!\w)"
_ACTIVATE = (
    r"(?:ссылк\w*\s+(?:\w+\s+){0,3}?(?:(?:не)?(?:активн|кликабельн)\w*|заработа\w*|откро\w*)"
    r"|(?:активир|активац)\w*\s+ссылк\w*"
    r"|сілтеме\w*\s+(?:\w+\s+){0,3}?белсен\w*"
    r"|(?:activate|enable)\s+(?:the\s+)?link"
    r"|link\s+(?:\w+\s+){0,3}?(?:active|clickable)\b)"
)
_GAP = r"[^.!?\n]{0,40}?"
REPLY_TO_ACTIVATE = _compile(
    rf"{_REPLY}\s+(?:цифру\s+|число\s+|букву\s+|with\s+)?{_ANSWER}{_GAP}{_ACTIVATE}",
    rf"{_ACTIVATE}{_GAP}{_REPLY}\s+(?:цифру\s+|число\s+|букву\s+|with\s+)?{_ANSWER}",
    rf"{_ACTIVATE}{_GAP}{_ANSWER}\s+(?:деп\s+)?{_REPLY}",
    rf"{_ANSWER}\s+деп\s+{_REPLY}{_GAP}{_ACTIVATE}",
)

# A full Kazakhstan number: +7 or 8, then 7xx and seven more digits.
_MOBILE = r"(?:\+7|8)[\s()-]*7\d\d[\s()-]*\d{3}[\s()-]*\d\d[\s()-]*\d\d"

_SUM = r"\$?\d(?:[\d\s.,]*\d)?\s*(?:тг|тенге|теңге|₸|kzt|tenge|\$|usd|долларов)?\s*"
_AMOUNT = rf"(?:{_SUM})?"
# "Скидка 20% в день рождения" is not a promised return. A return also needs an
# income word before the percentage, so "пеня 0,5% в день" does not count.
_NOT_A_RETURN = r"(?!\s+(?:рожд|покуп|оплат|заказ|доставк|открыт|регистрац))"

CATEGORY_RULES = [
    {
        "name": "fake_bank",
        "advice": "Банк никогда не просит код из СМС. Не отвечайте, позвоните в банк сами по номеру с карты.",
        "triggers": [
            "код из смс", "код из sms", "смс код", "смс кодын", "одноразовый код",
            "карта заблокирована", "картаңыз бұғатталды", "служба безопасности",
            "қауіпсіздік қызметі", "продиктуйте код", "назовите код", "сообщите код",
            "отдел безопасности",
            "code from the sms", "code from sms", "sms code", "one-time code",
            "card has been blocked", "card is blocked", "security service",
            "security department", "tell me the code", "tell us the code",
            "share the code", "dictate the code",
        ],
        # "Если это не вы, звоните +7 7..": the call-back number after a code is
        # the trap (docs/12 §12.5). A bank's short number (7111) does not count.
        "patterns": _compile(
            rf"(?:если\s+это\s+(?:были\s+)?не\s+вы|если\s+вы\s+не\s+\w+|не\s+вы\?){_GAP}{_MOBILE}",
            rf"(?:егер\s+)?бұл\s+сіз\s+болмасаңыз{_GAP}{_MOBILE}",
            rf"(?:if\s+(?:this|it)\s+(?:was|is)\s*(?:not|n't|n’t)\s+you|if\s+you\s+did\s+not\s+\w+|not\s+you\?){_GAP}{_MOBILE}",
        ),
    },
    {
        "name": "phishing",
        "advice": "Не переходите по ссылке. Проверьте домен вручную, мошенники подделывают адреса банков.",
        "triggers": [
            "перейдите по ссылке", "войдите по ссылке", "kaspii.kz", "kaspi-kz",
            "egov-kz", "подтвердите данные", "обновите данные", "по ссылке",
            "follow the link", "click the link", "click on the link",
            "log in via the link", "confirm your details", "update your details",
            "verify your details", "via the link",
        ],
        "decisive": REPLY_TO_ACTIVATE,
        # A look-alike domain: `kaspii.kz`, `egov-kz.site`, `kaspi.kz.secure-login.ru`.
        "links": (links.LOOKALIKE,),
    },
    {
        "name": "fake_prize",
        "advice": "Настоящие розыгрыши не требуют комиссию заранее. Не переводите деньги за «приз».",
        "triggers": [
            "вы выиграли", "поздравляем", "құттықтаймыз", "сыйлық", "ұтып алдыңыз",
            "компенсация", "оплатите комиссию", "переведите комиссию",
            "выплата", "победитель",
            # Not a bare "prize": it is a substring of scam domains
            # (wb-kz-prize.shop) and would pull bank and delivery scams in here.
            "congratulations",
            "your prize", "a prize", "prize draw", "cash prize", "compensation",
            "pay the fee", "pay a fee", "pay the commission", "payout", "winner",
        ],
        "patterns": _compile(
            # The word «приз» in any case, not «сюрприз», «приземлился» or «признание».
            r"(?<!\w)приз(?:а|у|ом|е|ы|ов|ам|ами|ах)?(?!\w)",
            # "You won", not "you won't be charged" or "you wonder".
            r"\byou(?:\s+have|'ve|’ve)?\s+won\b(?!['’]t)",
        ),
    },
    {
        "name": "fake_police",
        "advice": "Полиция и прокуратура не требуют переводить деньги на «безопасный счёт». Это мошенничество.",
        "triggers": [
            "полиция", "прокуратура", "следователь", "уголовное дело",
            "оформлен кредит", "безопасный счёт", "переведите деньги",
            "переведите средства", "переведите на безопасный",
            "police", "prosecutor", "investigator", "criminal case",
            "loan has been taken out", "safe account", "transfer the money",
            "transfer the funds", "transfer your money", "transfer to a safe",
        ],
    },
    {
        "name": "kaspi_scam",
        "advice": "Оплату и переводы делайте только в официальном приложении Kaspi, не по присланным ссылкам.",
        "triggers": [
            "kaspi.link", "каспи перевод", "перевод kaspi", "оплата kaspi",
            "оплатите через каспи", "подтвердите оплату",
            "kaspi transfer", "transfer via kaspi", "kaspi payment",
            "pay via kaspi", "pay through kaspi", "confirm the payment",
        ],
    },
    {
        # "Мама, я попал в аварию, срочно переведи на эту карту": a relative
        # in trouble, writing from a new number.
        "name": "fake_relative",
        "advice": "Не переводите деньги. Перезвоните родственнику сами по номеру, который знаете, и спросите, что случилось.",
        "patterns": _compile(
            # something happened
            r"попал[аи]?\s+в\s+(?:аварию|дтп|беду|полицию|реанимацию)",
            r"сбил[аи]?\s+(?:человека|пешехода|ребенка|ребёнка)",
            r"(?<!\w)я\s+в\s+полиции|меня\s+(?:задержал[аи]|арестовал[аи]|забрал[аи]\s+в\s+полицию)",
            r"апатқа\s+(?:түстім|түсіп\s+қалдым|түсті|ұшырадым|ұшырады)|адам\s+қағып\s+(?:алдым|кеттім)",
            r"полицияда(?:мын|\s+отырмын)|мені\s+(?:полиция\s+)?(?:ұстап\s+алды|ұстады|полицияға\s+алып\s+кетті)",
            r"i(?:'ve|\s+have)?\s+(?:had|been\s+in|got\s+into)\s+an?\s+(?:car\s+)?accident"
            r"|i\s+hit\s+(?:a\s+(?:man|woman|child|person|pedestrian)|someone)"
            r"|i'?m\s+(?:at|in)\s+the\s+police|i(?:'ve|\s+have)\s+been\s+(?:arrested|detained)",
            # money, now, to this card
            r"(?:срочно\s+)?нужн[ыао]\s+деньги|(?:тез|шұғыл|қазір)\s+ақша\s+керек",
            r"срочно\s+(?:переведи|скинь|кинь|отправь|положи)\w*",
            rf"(?:переведи|скинь|кинь|отправь|положи)\w*\s+(?:мне\s+)?{_AMOUNT}(?:деньги\s+)?на\s+(?:эту|новую|этот)\s+(?:карту|номер|сч[её]т)",
            r"(?:тез|шұғыл|жедел)\s+ақша\s+(?:аудар|сал|жібер)\w*",
            rf"{_AMOUNT}(?:мына|осы)\s+(?:карта|нөмір|шот)\w*\s+{_AMOUNT}(?:аудар|сал|жібер)\w*",
            r"urgently\s+need\s+(?:the\s+)?money|need\s+(?:the\s+)?money\s+(?:urgently|right\s+now|now)",
            rf"(?:send|transfer)\s+(?:me\s+)?{_AMOUNT}(?:the\s+)?(?:money\s+)?to\s+this\s+(?:card|number|account)",
            r"urgently\s+(?:send|transfer)|(?:send|transfer)\s+(?:the\s+)?money\s+urgently",
        ),
        "context": _compile(
            r"не\s+звони(?:те)?\b|не\s+могу\s+(?:говорить|разговаривать)",
            r"никому\s+не\s+говори\b|не\s+говори\s+(?:папе|маме|отцу|никому)\b",
            r"(?:это\s+)?мой\s+новый\s+номер|пиши\s+на\s+этот\s+номер",
            r"қоңырау\s+шалма\b|(?:ешкімге|әкеме|анама)\s+айтпа\b",
            r"жаңа\s+нөмір(?:ім)?\b|телефоным\s+(?:сынып|бұзылып)\s+қалды",
            r"don'?t\s+call(?:\s+me)?\b|can'?t\s+talk|don'?t\s+tell\s+(?:dad|mum|mom|anyone)\b|my\s+new\s+number",
        ),
    },
    {
        # Pyramids and fake brokers: an impossible or guaranteed return.
        "name": "fake_investment",
        "advice": "Гарантированного дохода не бывает. Не вкладывайте деньги по предложению из сообщения, проверьте компанию в реестре АРРФР.",
        "patterns": _compile(
            r"гарантированн\w+\s+(?:доход|прибыл|заработ|выплат)\w*",
            r"пассивн\w+\s+доход\w*",
            r"(?:доход|прибыл|доходност|зарабат|заработ|получ|начисл|выплат|инвест|депозит|вклад|ставк)\w*"
            rf"[^.!?\n]{{0,30}}?\d+(?:[.,]\d+)?\s?%\s*(?:в|за)\s+(?:день|сутки|неделю){_NOT_A_RETURN}",
            r"(?:доход|прибыль|доходность)\w*\s+(?:от\s+|до\s+)?\d+(?:[.,]\d+)?\s?%\s*(?:в|за)\s+месяц",
            rf"(?:получайте|получай|получите|зарабатывайте|зарабатывай)\s+(?:от\s+|до\s+|по\s+)?{_SUM}(?:(?:в|за|кажд\w+)\s+(?:день|неделю|месяц|сутки)|ежемесячно|ежедневно)",
            rf"заработ\w*\s+(?:из\s+дома\s+|на\s+дому\s+)?(?:от\s+|до\s+)?{_SUM}(?:в|за)\s+(?:день|неделю|сутки)",
            r"удво\w+\s+(?:ваш\w*\s+)?(?:деньги|вложени\w*|депозит\w*|капитал\w*|сбережени\w*)",
            r"(?:доход|прибыл)\w*\s+без\s+риск\w*",
            r"(?<!\w)(?:инвестируйте|инвестируй|вложите|вкладывайте|вложи|вкладывай)(?!\w)|начните\s+(?:инвестировать|зарабатывать)",
            r"кепілдендірілген\s+(?:табыс|пайда)\w*",
            r"пассивті\s+табыс\w*",
            r"тәуекелсіз\s+(?:табыс|пайда|инвестиция|кіріс)\w*",
            r"күніне\s+\d+(?:[.,]\d+)?\s?%(?!\s*(?:өсімпұл|айыппұл))",
            r"(?:айына|аптасына)\s+\d[\d\s]*(?:%|тг|теңге|₸)?\s*табыс\w*",
            r"инвестициялаңыз|инвестиция\s+салыңыз|салым\s+салыңыз",
            r"guaranteed\s+(?:income|returns?|profits?|earnings|payouts?)",
            r"passive\s+income",
            r"(?:earn|income|profit|return|yield|get|receive|invest|deposit)\w*[^.!?\n]{0,30}?\d+(?:\.\d+)?\s?%\s*(?:a|per|every)\s+(?:day|week)\b"
            r"|\d+(?:\.\d+)?\s?%\s+(?:daily|weekly)\s+(?:income|profit|returns?|earnings)",
            r"\d+(?:\.\d+)?\s?%\s+(?:return|profit|income)\s+(?:a|per|every)\s+(?:day|week|month)",
            rf"(?:earn|receive|get|make)\s+(?:from\s+|up\s+to\s+)?{_SUM}(?:a|per|every)\s+(?:day|week|month)\b",
            r"double\s+your\s+(?:money|investment|deposit|savings)|risk-?free\s+(?:income|profit|investment|returns?)",
            r"(?<!\w)invest\s+(?:now|today|from|just|only|\d)|start\s+investing",
        ),
    },
    {
        # "Привет, это ты на фото? Фото (9).apk": an Android installer that
        # reads SMS codes. A filename, not the word ".apk" in a warning.
        "name": "malware",
        "advice": "Не открывайте и не устанавливайте файлы .apk из сообщений: такая программа крадёт коды из SMS и деньги.",
        "decisive": _compile(r"[^\s«»\"'“”]+\.apk\b"),
    },
]


@dataclass
class RuleMatch:
    category: str | None = None
    triggers: list[str] = field(default_factory=list)
    advice: str = SAFE_ADVICE
    weight: int = 0


def find(text: str) -> RuleMatch:
    """The category with the most evidence; ties go to more triggers, then to the earlier rule."""
    lowered = text.lower()
    found_links = links.find(lowered)
    best = RuleMatch()

    for rule in CATEGORY_RULES:
        hits = [trigger for trigger in rule.get("triggers", []) if trigger in lowered]
        hits += _found(rule.get("patterns", []), lowered)
        decisive = _found(rule.get("decisive", []), lowered)
        decisive += [link.text for link in found_links if link.kind in rule.get("links", ())]
        decisive = list(dict.fromkeys(decisive))
        # The same text is not counted twice: `egov-kz` inside `egov-kz.online`.
        hits = [hit for hit in hits if not any(hit in signal for signal in decisive)]
        if hits or decisive:
            hits += _found(rule.get("context", []), lowered)

        triggers = decisive + hits
        weight = DECISIVE * len(decisive) + len(hits)
        if (weight, len(triggers)) > (best.weight, len(best.triggers)):
            best = RuleMatch(rule["name"], triggers, rule["advice"], weight)

    return best


def match(text: str) -> tuple[str | None, list[str], str]:
    found = find(text)
    return found.category, found.triggers, found.advice


def score(weight: int) -> float:
    """Probability for the evidence of one category: each trigger counts 1, a decisive one 2."""
    if weight == 0:
        return 0.05
    if weight == 1:
        return 0.55
    if weight == 2:
        return 0.82
    return 0.94


def _found(patterns: list[re.Pattern], lowered: str) -> list[str]:
    return [found.group() for pattern in patterns if (found := pattern.search(lowered))]
