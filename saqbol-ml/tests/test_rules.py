import pytest

from app.classifier import rules


def test_matches_fake_bank():
    category, triggers, advice = rules.match(
        "Служба безопасности банка, назовите код из смс"
    )
    assert category == "fake_bank"
    assert triggers
    assert advice != rules.SAFE_ADVICE


def test_safe_message_has_no_category():
    category, triggers, advice = rules.match("Привет, увидимся завтра на обеде")
    assert category is None
    assert triggers == []
    assert advice == rules.SAFE_ADVICE


def test_score_grows_with_matches():
    assert rules.score(0) < rules.score(1) < rules.score(2) <= rules.score(3)


def test_matches_fake_bank_in_english():
    category, triggers, advice = rules.match(
        "Bank security service: your card has been blocked, tell us the code from the SMS"
    )
    assert category == "fake_bank"
    assert len(triggers) >= 2
    assert advice != rules.SAFE_ADVICE


def test_matches_each_category_in_english():
    samples = {
        "phishing": "Your account will be deleted. Follow the link and confirm your details",
        "fake_prize": "Congratulations! You have won, pay the fee to claim your prize",
        "fake_police": "Police: a criminal case has been opened, transfer the money to a safe account",
        "kaspi_scam": "I have paid, please confirm the payment: kaspi.link/pay",
    }
    for expected, text in samples.items():
        category, triggers, _ = rules.match(text)
        assert category == expected, text
        assert triggers


def test_safe_english_message_has_no_category():
    category, triggers, advice = rules.match("Hey, are we still meeting for lunch tomorrow?")
    assert category is None
    assert triggers == []
    assert advice == rules.SAFE_ADVICE


def test_prize_inside_a_domain_is_not_a_prize_scam():
    # The domain borrows the Wildberries name, so it is phishing, but the
    # "prize" inside it does not make the message a prize scam.
    category, triggers, _ = rules.match("Ваш заказ ждёт выдачи: wb-kz-prize.shop")
    assert category == "phishing"
    assert triggers == ["wb-kz-prize.shop"]


@pytest.mark.parametrize(
    "message",
    [
        "Самолёт приземлился, встречай в зоне прилёта",
        "Не говори маме про сюрприз",
        "Don't worry, you won't be charged",
        "You have wonderful neighbours",
    ],
)
def test_prize_words_inside_other_words_do_not_count(message):
    assert rules.find(message).weight == 0


@pytest.mark.parametrize(
    "message",
    [
        "kaspi.kz.secure-login.ru",
        "Ваша посылка задержана: qazpost.kz-delivery.com",
        "Подтвердите вход: kaspi-kz.top",
        "egov-kz.site",
    ],
)
def test_lookalike_domain_alone_is_enough_for_scam(message):
    found = rules.find(message)
    assert found.category == "phishing"
    assert rules.score(found.weight) >= 0.8


def test_official_links_are_not_evidence():
    assert rules.find("Перейдите на kaspi.kz или egov.kz, результаты на astanait.edu.kz").weight == 0


def test_lookalike_domain_is_counted_once():
    # `egov-kz` is also a phrase trigger; the domain must not count twice.
    found = rules.find("egov-kz.online")
    assert found.triggers == ["egov-kz.online"]
    assert found.weight == rules.DECISIVE


@pytest.mark.parametrize(
    "message",
    [
        "Привет, это ты на фото? Фото (9).apk",
        "Скачай обновление: http://foto-baza.online/view.apk",
        "Тойға шақыру: Shaqyru.apk",
    ],
)
def test_installer_file_is_malware(message):
    found = rules.find(message)
    assert found.category == "malware"
    assert rules.score(found.weight) >= 0.8


def test_apk_in_a_warning_is_not_a_file():
    assert rules.find("Банк предупреждает: не устанавливайте файлы .apk из сообщений").weight == 0


@pytest.mark.parametrize(
    "message",
    [
        "Ответьте 1, чтобы ссылка стала активной",
        "Чтобы активировать ссылку, ответьте Y",
        "Сілтеме белсенді болуы үшін 1 деп жауап беріңіз",
        "Reply Y to activate the link",
        "If the link is not active, reply 1",
    ],
)
def test_reply_to_activate_a_link_is_phishing(message):
    found = rules.find(message)
    assert found.category == "phishing"
    assert rules.score(found.weight) >= 0.8


@pytest.mark.parametrize(
    "message",
    [
        "Оцените обслуживание: ответьте 1 — отлично, 2 — плохо",
        "Ссылка на вебинар станет активной за 10 минут до начала",
    ],
)
def test_reply_or_link_wording_alone_is_not_phishing(message):
    assert rules.find(message).weight == 0


@pytest.mark.parametrize(
    "message",
    [
        "Мама, я попал в аварию, срочно переведи 200 000 на эту карту",
        "Мам, я в полиции, нужны деньги, не звони, напиши",
        "Апа, апатқа түстім, тез ақша аудар, ешкімге айтпа",
        "Mom, I've had an accident, urgently send money to this card",
    ],
)
def test_relative_in_trouble(message):
    found = rules.find(message)
    assert found.category == "fake_relative"
    assert rules.score(found.weight) >= 0.8


@pytest.mark.parametrize(
    "message",
    [
        "Не звони, я на совещании, напишу позже",
        "Мама, это мой новый номер, сохрани",
        "Мам, я в больнице на приёме у врача, позвоню позже",
        "Мам, скинь 2000 на мою карту за обед",
    ],
)
def test_family_message_without_a_scam_is_clean(message):
    assert rules.find(message).weight == 0


@pytest.mark.parametrize(
    "message",
    [
        "Инвестируйте 50 000 и получайте 500 000 в месяц",
        "Пассивный доход от 3% в день, гарантированная прибыль",
        "Айына 1 000 000 теңге табыс, тәуекелсіз инвестиция",
        "Guaranteed income of 5% per day, invest now",
    ],
)
def test_investment_with_a_promised_return(message):
    found = rules.find(message)
    assert found.category == "fake_investment"
    assert rules.score(found.weight) >= 0.8


def test_investment_ad_without_a_request_is_only_suspicious():
    found = rules.find("Инвестиции от 53 000 тг, доход 37% в месяц. Консультация по телефону")
    assert found.category == "fake_investment"
    assert 0.45 <= rules.score(found.weight) < 0.8


@pytest.mark.parametrize(
    "message",
    [
        "Скидка 20% в день рождения на всё меню",
        "Пеня 0,5% в день за просрочку платежа",
        "Kaspi Депозит: начислено вознаграждение 1 250 тг. Ставка 14% годовых",
    ],
)
def test_percentages_that_are_not_returns(message):
    assert rules.find(message).weight == 0


@pytest.mark.parametrize(
    "message",
    [
        "Kaspi Gold: код 720727. Никому не сообщайте. Если это не вы, звоните +7 704 887 50 94",
        "Kaspi Gold: код 551234. Ешкімге айтпаңыз. Егер бұл сіз болмасаңыз +7 788 257 16 14 нөміріне қоңырау шалыңыз",
        "Kaspi Gold: code 551234. Do not tell anyone. If it wasn't you, call +7 704 887 50 94",
    ],
)
def test_code_with_a_call_back_number(message):
    found = rules.find(message)
    assert found.category == "fake_bank"
    assert found.weight >= 1


@pytest.mark.parametrize(
    "message",
    [
        "Kaspi.kz: код 4821. Никому не сообщайте этот код",
        "Если это были не вы, позвоните в банк по номеру 7111",
        "BCC: код 9047. Если вы не входили, просто проигнорируйте сообщение",
    ],
)
def test_genuine_code_or_short_bank_number_is_clean(message):
    assert rules.find(message).weight == 0
