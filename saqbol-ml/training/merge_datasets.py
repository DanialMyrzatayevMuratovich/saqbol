"""Merge the labelled corpora into the single file training reads.

Sources keep their own shape, so this is the one place that knows how to line
them up. Every row that has an English rendering in translations_en.csv
(`text` -> `text_en`) is also added in English, pointing back at its original
through `translated_from`. Rerun after adding or updating any source:

    python training/merge_datasets.py

Equal English sentences are written once, so `translated_from` can name only one
of their originals. The `family` column keeps the rest: it is computed from every
mapping in translations_en.csv before deduplication, and the trainers keep a
family inside one fold.
"""

import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from families import family_ids  # noqa: E402

SEED = os.getenv("SEED_CSV", "data/seed.csv")
CORPUS = os.getenv("CORPUS_CSV", "data/saqbol_sms_dataset_v1.csv")
# Hand-written examples of schemes the template corpus lacks (SAQ-108). Same
# shape as the corpus, appended after it.
PATTERNS = os.getenv("PATTERNS_CSV", "data/synthetic_patterns.csv")
TRANSLATIONS = os.getenv("TRANSLATIONS_CSV", "data/translations_en.csv")
OUT = os.getenv("TRAIN_CSV", "data/train.csv")

# Categories the rules engine does not emit — they describe non-scam rows and
# would otherwise leak a label into the category column.
NON_SCAM_CATEGORIES = {"legitimate", "grey_marketing"}

# The `synthetic` prefix matters: evaluation treats every other source as a
# real message, and a translation of one is not.
TRANSLATION_SOURCE = "synthetic_translation_en"

FIELDS = ["text", "label", "category", "lang", "source", "translated_from", "family"]


def merge(
    seed: list[dict[str, str]],
    corpus: list[dict[str, str]],
    translations: list[dict[str, str]],
) -> tuple[list[dict[str, str]], int, int]:
    """Return the merged rows, the seed count and the count of original rows."""
    rows: list[dict[str, str]] = []
    seen: set[str] = set()

    for row in seed:
        text = row["text"].strip()
        if not text or text in seen:
            continue
        seen.add(text)
        rows.append({
            "text": text,
            "label": row["label"],
            "category": row.get("category", ""),
            "lang": "",
            "source": "seed",
        })

    seed_count = len(rows)

    for row in corpus:
        text = row["text"].strip()
        # Exact duplicates only: near-duplicates are real signal here, and
        # the trainer handles them by grouping folds on the template.
        if not text or text in seen:
            continue
        seen.add(text)
        category = row.get("category", "")
        rows.append({
            "text": text,
            "label": row["label"],
            "category": "" if category in NON_SCAM_CATEGORIES else category,
            "lang": row.get("lang", ""),
            "source": row.get("source", ""),
        })

    original_count = len(rows)
    originals = {row["text"] for row in rows}
    english = {row["text"]: row["text_en"].strip() for row in translations}

    for row in rows[:original_count]:
        text = english.get(row["text"], "")
        # Siblings of one template can collapse into the same English sentence.
        if not text or text in seen:
            continue
        seen.add(text)
        rows.append({
            "text": text,
            "label": row["label"],
            "category": row["category"],
            "lang": "en",
            "source": TRANSLATION_SOURCE,
            "translated_from": row["text"],
        })

    # Every mapping of a row that is in the file, including the ones whose
    # English sentence was already there and so got no row of its own.
    links = [
        (row["text"], row["text_en"].strip())
        for row in translations
        if row["text"] in originals and row["text_en"].strip() in seen
    ]
    for row, family in zip(rows, family_ids([row["text"] for row in rows], links)):
        row["family"] = family

    return rows, seed_count, original_count


def read_csv(path: str) -> list[dict[str, str]]:
    with open(path, encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def main() -> None:
    corpus = read_csv(CORPUS) + read_csv(PATTERNS)
    rows, seed_count, original_count = merge(read_csv(SEED), corpus, read_csv(TRANSLATIONS))

    with open(OUT, "w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=FIELDS, restval="")
        writer.writeheader()
        writer.writerows(rows)

    print(
        f"{OUT}: {len(rows)} rows ({seed_count} seed + {original_count - seed_count} corpus"
        f" + {len(rows) - original_count} translated to English),"
        f" {len({row['family'] for row in rows})} families"
    )


if __name__ == "__main__":
    main()
