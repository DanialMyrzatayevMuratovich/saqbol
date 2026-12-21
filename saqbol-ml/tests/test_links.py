import re

import pytest

from app.classifier import links


def kinds(text):
    return [(link.text, link.kind) for link in links.find(text)]


@pytest.mark.parametrize(
    "text, host",
    [
        ("https://kaspi.kz", "kaspi.kz"),
        ("Kaspi.kz: код 4821", "Kaspi.kz"),
        ("sms.kaspi.kz", "sms.kaspi.kz"),
        ("https://www.kaspi.kz/pay?id=7", "www.kaspi.kz"),
        ("Результаты на сайте astanait.edu.kz.", "astanait.edu.kz"),
        ("Кабинет налогоплательщика: cabinet.kgd.gov.kz", "cabinet.kgd.gov.kz"),
        ("egov.kz-ке кіріңіз", "egov.kz"),
        ("info@post.kz", "post.kz"),
    ],
)
def test_official_domains(text, host):
    assert kinds(text) == [(host, links.OFFICIAL)]


@pytest.mark.parametrize(
    "host",
    [
        "qazpost.kz-delivery.com",
        "kaspi-kz.top",
        "egov-kz.site",
        "kaspi.kz.secure-login.ru",
        "kaspii.kz",
        "halyk-verify.xyz",
        "wb-kz-prize.shop",
        "bonus-kz.click",
        "k\u0430spi.kz",  # Cyrillic "а"
    ],
)
def test_lookalike_domains(host):
    assert kinds(f"Перейдите: {host}") == [(host, links.LOOKALIKE)]


@pytest.mark.parametrize(
    "text, kind",
    [
        ("https://bit.ly/3kZp9Qx", links.SHORTENER),
        ("clck.ru/3BfK2a", links.SHORTENER),
        ("magnum.kz", links.OTHER),
        ("kz.example.com", links.OTHER),
        ("t.me/news", links.OTHER),
        ("http://185.22.1.4/login", links.OTHER),
    ],
)
def test_other_kinds(text, kind):
    assert [found.kind for found in links.find(text)] == [kind]


@pytest.mark.parametrize(
    "text",
    ["Mr.Smith, e.g. т.е. 10.12.2026", "Скидка 3.5%", "Фото (9).apk", "photo.apk", "Kaspi Gold"],
)
def test_text_without_links(text):
    assert links.find(text) == []


def test_trailing_punctuation_is_not_part_of_the_link():
    text = "Оплата: kaspi.kz/pay)."
    (link,) = links.find(text)
    assert text[link.start : link.end] == "kaspi.kz/pay"


@pytest.mark.parametrize(
    "text",
    [
        "https://kaspi.kz",
        "Подробнее на egov.kz и astanait.edu.kz",
        "kaspi.kz.secure-login.ru",
        "Ваш заказ: wb-kz-prize.shop",
        "bonus-kz.click",
        "Перейдите: kaspii.kz",
    ],
)
def test_the_model_never_reads_kz_or_a_brand_from_a_link(text):
    words = re.findall(r"\w\w+", links.typed_text(text))
    assert "kz" not in words
    assert not any(word.startswith(("kaspi", "egov", "astanait", "wb")) for word in words)


def test_typed_text_keeps_the_kind_and_the_words_of_the_host():
    assert links.typed_text("Kaspi: https://kaspi.kz").split() == ["kaspi:", "link_official"]
    assert links.typed_text("Войти: halyk-verify.xyz").split() == ["войти:", "link_lookalike", "verify", "xyz"]
    assert links.typed_text("Фото: foto-view.site/7.apk").split() == ["фото:", "link_other", "foto", "view", "site", "apk"]
