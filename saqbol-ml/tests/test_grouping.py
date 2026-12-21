import csv
import os
import sys
from collections import defaultdict

import numpy as np
from sklearn.model_selection import GroupKFold

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "training"))
sys.path.insert(0, ROOT)
from evaluate_real import load, synthetic_training_index  # noqa: E402
from merge_datasets import FIELDS, merge  # noqa: E402
from train_baseline import load_dataset, template_families, template_of  # noqa: E402

DATA = os.path.join(ROOT, "data")


def read(name):
    with open(os.path.join(DATA, name), encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def folds_of(texts, labels, groups):
    fold = [0] * len(texts)
    for k, (_, test_index) in enumerate(GroupKFold(n_splits=5).split(texts, labels, groups)):
        for i in test_index:
            fold[i] = k
    return fold


def test_translations_that_collapse_together_join_their_originals():
    texts = [
        "Ваш код 1234, никому не говорите",
        "Сіздің кодыңыз 5678, ешкімге айтпаңыз",
        "Your code is 1234, do not tell anyone",
        "Your code is 9999, do not tell anyone",
        "Привет, встречаемся завтра",
    ]
    originals = ["", "", texts[0], texts[1], ""]

    groups = template_families(texts, originals)

    # The two English rows share a template, so both originals end up together.
    assert len({groups[0], groups[1], groups[2], groups[3]}) == 1
    assert groups[4] != groups[0]


def test_merge_keeps_every_parent_of_a_deduplicated_english_sentence():
    corpus = [
        {"text": "Картаңыз бұғатталды, кодты айтыңыз", "label": "scam", "source": "synthetic_template_kz"},
        {"text": "Ваша карта заблокирована, назовите код", "label": "scam", "source": "synthetic_template_kz"},
        {"text": "Жиналыс ертең сағат 10-да", "label": "safe", "source": "synthetic_template_kz"},
    ]
    english = "Your card is blocked, tell us the code"
    translations = [
        {"text": corpus[0]["text"], "text_en": english},
        # Same English sentence again: no second row, but the link must survive.
        {"text": corpus[1]["text"], "text_en": english},
        {"text": corpus[2]["text"], "text_en": "The meeting is tomorrow at 10"},
    ]

    rows, _, original_count = merge([], corpus, translations)
    by_text = {row["text"]: row for row in rows}

    assert len(rows) == original_count + 2
    assert by_text[english]["translated_from"] == corpus[0]["text"]
    family = by_text[corpus[0]["text"]]["family"]
    assert by_text[corpus[1]["text"]]["family"] == family
    assert by_text[english]["family"] == family
    assert by_text[corpus[2]["text"]]["family"] != family

    texts = [row["text"] for row in rows]
    groups = template_families(
        texts, [row.get("translated_from", "") for row in rows], [row["family"] for row in rows]
    )
    assert groups[texts.index(corpus[1]["text"])] == groups[texts.index(english)]


def test_merge_links_a_translation_that_equals_an_existing_original():
    corpus = [
        {"text": "Сіздің кодыңыз 1234, ешкімге айтпаңыз", "label": "scam", "source": "synthetic_template_kz"},
        {"text": "Your code is 1234, do not tell anyone", "label": "scam", "source": "seed_en"},
    ]
    translations = [{"text": corpus[0]["text"], "text_en": corpus[1]["text"]}]

    rows, _, original_count = merge([], corpus, translations)

    # The English sentence is already an original row, so no translation row is added.
    assert len(rows) == original_count
    assert rows[0]["family"] == rows[1]["family"]


def test_family_ids_do_not_depend_on_row_order():
    corpus = [
        {"text": "Ваш код 1234", "label": "scam", "source": "synthetic_template_kz"},
        {"text": "Сіздің кодыңыз 1234", "label": "scam", "source": "synthetic_template_kz"},
    ]
    translations = [{"text": row["text"], "text_en": "Your code is 1234"} for row in corpus]

    forward, _, _ = merge([], corpus, translations)
    backward, _, _ = merge([], corpus[::-1], translations[::-1])

    assert {row["text"]: row["family"] for row in forward} == {row["text"]: row["family"] for row in backward}


def test_committed_train_csv_is_the_merge_of_its_sources():
    corpus = read("saqbol_sms_dataset_v1.csv") + read("synthetic_patterns.csv")
    rows, _, _ = merge(read("seed.csv"), corpus, read("translations_en.csv"))
    expected = [{field: row.get(field, "") for field in FIELDS} for row in rows]

    assert read("train.csv") == expected, "rerun training/merge_datasets.py"


def test_every_source_translation_pair_shares_a_fold():
    texts, labels, groups = load_dataset(os.path.join(DATA, "train.csv"))
    fold = folds_of(texts, labels, groups)
    index = {text: i for i, text in enumerate(texts)}

    pairs = [(row["text"], row["text_en"].strip()) for row in read("translations_en.csv")]
    # Every mapping must be checkable: a translation missing from train.csv would hide a leak.
    assert all(original in index and english in index for original, english in pairs)

    split = [(o, e) for o, e in pairs if fold[index[o]] != fold[index[e]]]
    assert split == [], f"{len(split)} original/translation pairs span folds"


def test_no_source_translation_pair_crosses_the_c_split():
    _, _, non_template, groups = load(os.path.join(DATA, "train.csv"))
    texts = [row["text"] for row in read("train.csv")]
    index = {text: i for i, text in enumerate(texts)}
    train = set(synthetic_training_index(non_template, groups).tolist())
    test = set(np.flatnonzero(non_template).tolist())

    crossing = [
        row["text"]
        for row in read("translations_en.csv")
        for a, b in [(index[row["text"]], index[row["text_en"].strip()])]
        if (a in test and b in train) or (b in test and a in train)
    ]
    assert crossing == []


def test_no_template_family_spans_folds_in_the_committed_corpus():
    texts, labels, groups = load_dataset(os.path.join(DATA, "train.csv"))
    originals = [row.get("translated_from") or "" for row in read("train.csv")]
    fold = folds_of(texts, labels, groups)

    folds = defaultdict(set)
    for i, text in enumerate(texts):
        folds[template_of(text)].add(fold[i])
        if originals[i]:
            folds[template_of(originals[i])].add(fold[i])

    spanning = [template for template, members in folds.items() if len(members) > 1]
    assert spanning == [], f"{len(spanning)} template families span folds"
