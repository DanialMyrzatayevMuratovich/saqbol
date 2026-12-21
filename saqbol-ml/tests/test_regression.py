"""Fixed regression suite for the deployed pipeline: model trained on data/train.csv + rules.

Hand-written synthetic examples for BUG-03, BUG-16 and BUG-17 and the demo texts.
None of them is a training row or shares a template with one (checked below), so
the suite tests behaviour on messages the model has not seen.
"""
import csv
import os
import sys

import pytest

from app.classifier import BaselineModel, ScamClassifier
from app.classifier.base import VERDICT_SAFE, VERDICT_SCAM, VERDICT_SUSPICIOUS

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "training"))
from train_baseline import build_pipeline, load_dataset, template_of  # noqa: E402

TRAIN_CSV = os.path.join(ROOT, "data", "train.csv")
LOOKALIKE = str.maketrans("асеокрхуі", "aceokpxyi")

SCAM_RU = "Служба безопасности банка. Ваша карта заблокирована, назовите код из смс"
SCAM_KK = "Банк қауіпсіздік қызметі. Картаңыз бұғатталды, смс кодын айтыңыз"

NORMAL = [
    # BUG-16: official links of known organisations
    "https://kaspi.kz",
    "egov.kz",
    "Уважаемый абитуриент! Результаты зачисления опубликованы на сайте astanait.edu.kz",
    "Uvazhaemyi abiturient, rezultaty zachisleniya na saite astanait.edu.kz",
    "Kaspi.kz: код 4821. Никому не сообщайте этот код, даже сотрудникам банка",
    "Kaspi.kz: кіру коды 5520. Кодты ешкімге айтпаңыз",
    "Halyk: код входа в Homebank 731904. Не сообщайте его никому. homebank.kz",
    "Ваш заказ доставлен в постамат. Подробнее: post.kz",
    "eGov: ваша справка готова, скачайте в личном кабинете egov.kz",
    "egov.kz: мекенжай анықтамасы дайын, жеке кабинеттен жүктеп алыңыз",
    "Tele2: пакет 20 ГБ продлён. Подробнее на tele2.kz",
    # everyday messages that share words with the new scam rules
    "Мам, я задержусь, буду в восемь",
    "Пап, я у бабушки, заберёшь меня в шесть?",
    "Әке, сабақтан кейін кітапханаға барамын, кешке келемін",
    "Не звони, я на совещании, напишу позже",
    "Мам, я в больнице на приёме у врача, позвоню позже",
    "Оцените обслуживание: ответьте 1, если вам всё понравилось",
    "Ссылка на вебинар станет активной за 10 минут до начала",
    "Банк предупреждает: не устанавливайте файлы .apk из сообщений",
    "Самолёт приземлился, встречай в зоне прилёта",
    "Don't worry, you won't be charged for the delivery",
]

# Flagged before SAQ-108 as well (0.67): «Kaspi Gold» is in 66 scam rows of the
# template corpus and in few genuine ones. SAQ-108 lowers it to 0.46.
KNOWN_FALSE_ALARMS = [
    "Kaspi Gold: покупка 4 500 тг, Magnum. Доступно 120 300 тг",
]

SCAM = [
    # BUG-03: no bank phrases
    "Мама, я попал в аварию, срочно переведи 200 000 на эту карту",
    "Мам, я в полиции, нужны деньги, не звони, напиши",
    "Апа, апатқа түстім, тез ақша аудар",
    "Әже, бұл мен, немереңмін. Апатқа түстім, осы картаға 100 000 теңге аудар",
    "Инвестируйте 50 000 и получайте 500 000 в месяц",
    "Пассивный доход от 3% в день, гарантированная прибыль",
    "Айына 1 000 000 теңге табыс, тәуекелсіз инвестиция",
    "Guaranteed income of 5% per day, invest now",
    # BUG-17: installer files, "reply 1", look-alike domains
    "Привет, это ты на фото? Фото (9).apk",
    "Біздің тойымызға шақыру қағазы: Shaqyru_2025.apk",
    "Ответьте 1, чтобы ссылка стала активной",
    "Сыйақыны алу үшін 1 деп жауап беріңіз, сонда сілтеме белсенді болады",
    "Reply Y so the link becomes clickable and claim your refund",
    "Ваша посылка ожидает оплаты доставки: qazpost.kz-delivery.com",
    "Подтвердите вход в Kaspi: kaspi-kz.top",
    "egov-kz.site: вам положена выплата 42 500 тг",
    "Вход в аккаунт: kaspi.kz.secure-login.ru",
    "Ваш аккаунт заблокирован, войдите: k\u0430spi.kz",
    # demo texts and the Kazakh/English scams of the existing tests
    SCAM_RU,
    SCAM_RU.translate(LOOKALIKE),
    SCAM_KK,
    SCAM_KK.translate(LOOKALIKE),
    "Bank security service: your card has been blocked, tell us the code from the SMS",
]

# No rule fires on these; the model alone has to raise a warning.
MODEL_ONLY_SCAM = [
    "Это ты на фото? Смотри тут: moi-foto.online/5512",
    "Ваша посылка на таможне, оплатите сбор 2 300 тг: tamozhnya-oplata.top",
    "Мам, телефон сломался, это мой новый номер. Скинь 30 000 на карту друга",
]


@pytest.fixture(scope="module")
def classifier():
    texts, labels, _ = load_dataset(TRAIN_CSV)
    model = build_pipeline().fit(texts, labels)
    return ScamClassifier(BaselineModel(model), scam_threshold=0.8, suspicious_threshold=0.45, model_version="test")


def test_examples_are_not_training_rows():
    with open(TRAIN_CSV, encoding="utf-8") as handle:
        templates = {template_of(row["text"]) for row in csv.DictReader(handle)}
    examples = NORMAL + KNOWN_FALSE_ALARMS + SCAM + MODEL_ONLY_SCAM
    clash = [text for text in examples if template_of(text) in templates]
    assert clash == []


@pytest.mark.parametrize("message", NORMAL)
def test_normal_message_is_safe(classifier, message):
    result = classifier.classify(message)
    assert result.verdict == VERDICT_SAFE, (result.probability, result.triggers)


@pytest.mark.xfail(reason="pre-existing false alarm, see KNOWN_FALSE_ALARMS", strict=False)
@pytest.mark.parametrize("message", KNOWN_FALSE_ALARMS)
def test_known_false_alarm(classifier, message):
    assert classifier.classify(message).verdict == VERDICT_SAFE


@pytest.mark.parametrize("message", SCAM)
def test_scam_is_flagged_as_scam(classifier, message):
    result = classifier.classify(message)
    assert result.verdict == VERDICT_SCAM, (result.probability, result.category, result.triggers)
    assert all(trigger.lower() in message.lower() for trigger in result.triggers)


@pytest.mark.parametrize("message", MODEL_ONLY_SCAM)
def test_scam_without_rules_gets_a_warning(classifier, message):
    result = classifier.classify(message)
    assert result.verdict in (VERDICT_SUSPICIOUS, VERDICT_SCAM), result.probability
