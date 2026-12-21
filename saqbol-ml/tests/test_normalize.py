import pytest

from app.classifier import BaselineModel, ScamClassifier
from app.classifier.base import VERDICT_SAFE, VERDICT_SCAM
from app.classifier.normalize import normalize

SCAM_RU = "Служба безопасности банка. Ваша карта заблокирована, назовите код из смс"
SCAM_KK = "Банк қауіпсіздік қызметі. Картаңыз бұғатталды, смс кодын айтыңыз"
LOOKALIKE = str.maketrans("асеокрхуі", "aceokpxyi")


@pytest.fixture
def classifier():
    return ScamClassifier(
        model=BaselineModel(None),
        scam_threshold=0.8,
        suspicious_threshold=0.45,
        model_version="test",
    )


@pytest.mark.parametrize("message", [SCAM_RU, SCAM_KK])
def test_lookalike_letters_are_restored(message):
    disguised = message.translate(LOOKALIKE)
    assert disguised != message
    assert normalize(disguised).text == message


@pytest.mark.parametrize(
    "disguised",
    [
        SCAM_RU.translate(LOOKALIKE),
        SCAM_RU.replace("код", "к\u200bод").replace("карта", "кар\u00adта"),
        SCAM_RU.replace("заблокирована", "забл0кирована").replace("код", "к0д"),
        "Служба безопасности банка. Назовите к о д из с м с",
        "Служба безопасности банка. Назовите к.о.д из с.м.с",
    ],
)
def test_disguised_scam_keeps_the_verdict(classifier, disguised):
    assert classifier.classify(disguised).verdict == VERDICT_SCAM


@pytest.mark.parametrize(
    "message",
    [
        "Kaspi Gold: покупка 4 500 тг, Magnum. Доступно 120 300 тг",
        "Перейдите на kaspi.kz или egov.kz",
        "Код 3030, рейс KC 103 в 10:30, место 3А",
        "Анашым, мен бүгін кешігемін, сегізде келемін",
        "Kaspiге кіріңіз, WhatsAppтан жазыңыз, SMSке жауап беріңіз",
        "A B C",
        "",
    ],
)
def test_ordinary_text_is_not_changed(message):
    assert normalize(message).text == message


def test_triggers_keep_the_spelling_of_the_message(classifier):
    disguised = SCAM_RU.translate(LOOKALIKE)
    result = classifier.classify(disguised)
    assert result.triggers
    assert all(trigger in disguised.lower() for trigger in map(str.lower, result.triggers))


def test_safe_message_stays_safe(classifier):
    message = "Мам, я задержусь, буду в восемь".translate(LOOKALIKE)
    assert classifier.classify(message).verdict == VERDICT_SAFE
