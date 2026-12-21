"""How often the deployed pipeline warns, by label: false alarms on normal messages.

Every row of data/train.csv is classified by the service pipeline (normaliser,
model, rules, thresholds 0.8 and 0.45) with a model that did not see the row's
family: 5-fold GroupKFold over the families train_baseline.py uses. The tables
count the verdicts per label; the "flagged" columns are what a user would see as
a warning on a normal message.

The corpus has no provenance-verified received SMS (docs/12 §12.4), so the
numbers compare versions of the pipeline; they are not real-world rates.

Run from saqbol-ml/:

    python training/evaluate_verdicts.py
"""

import csv
import os
import sys
from collections import Counter

from sklearn.model_selection import GroupKFold

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

from app.classifier import BaselineModel, ScamClassifier  # noqa: E402
from app.classifier.base import VERDICT_SAFE, VERDICT_SCAM, VERDICT_SUSPICIOUS  # noqa: E402
from train_baseline import build_pipeline, load_dataset  # noqa: E402

DATA_PATH = os.getenv("TRAIN_CSV", "data/train.csv")
SCAM_THRESHOLD = float(os.getenv("SCAM_THRESHOLD", "0.8"))
SUSPICIOUS_THRESHOLD = float(os.getenv("SUSPICIOUS_THRESHOLD", "0.45"))
FOLDS = 5
LABELS = ("safe", "suspicious", "scam")
VERDICTS = (VERDICT_SAFE, VERDICT_SUSPICIOUS, VERDICT_SCAM)


def out_of_fold_verdicts(texts: list[str], labels: list[int], groups: list[str]) -> list[str]:
    verdicts = [""] * len(texts)
    for train, test in GroupKFold(n_splits=FOLDS).split(texts, labels, groups):
        model = build_pipeline().fit([texts[i] for i in train], [labels[i] for i in train])
        classifier = ScamClassifier(BaselineModel(model), SCAM_THRESHOLD, SUSPICIOUS_THRESHOLD, "evaluation")
        for i in test:
            verdicts[i] = classifier.classify(texts[i]).verdict
    return verdicts


def table(name: str, members: list[int], rows: list[dict], verdicts: list[str]) -> list[str]:
    counts = Counter((rows[i]["label"], verdicts[i]) for i in members)
    lines = [
        f"### {name} ({len(members):,} rows)",
        "",
        "| Label | n | safe | suspicious | scam | flagged (suspicious or scam) |",
        "|---|---|---|---|---|---|",
    ]
    for label in LABELS:
        n = sum(counts[label, verdict] for verdict in VERDICTS)
        if not n:
            continue
        flagged = counts[label, VERDICT_SUSPICIOUS] + counts[label, VERDICT_SCAM]
        cells = " | ".join(str(counts[label, verdict]) for verdict in VERDICTS)
        lines.append(f"| {label} | {n:,} | {cells} | {flagged} ({flagged / n:.1%}) |")
    return lines + [""]


def main() -> None:
    with open(DATA_PATH, encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    texts, labels, groups = load_dataset(DATA_PATH)
    verdicts = out_of_fold_verdicts(texts, labels, groups)

    cohorts = {"All rows": list(range(len(rows)))}
    cohorts["Non-template rows (source not `synthetic*`)"] = [
        i for i, row in enumerate(rows) if not row["source"].startswith("synthetic")
    ]
    for source in sorted({row["source"] for row in rows}):
        cohorts[f"Source `{source}`"] = [i for i, row in enumerate(rows) if row["source"] == source]

    print(f"Data: {DATA_PATH}, {len(rows):,} rows, {len(set(groups)):,} families; "
          f"thresholds scam {SCAM_THRESHOLD}, suspicious {SUSPICIOUS_THRESHOLD}; {FOLDS}-fold GroupKFold.\n")
    for name, members in cohorts.items():
        print("\n".join(table(name, members, rows, verdicts)))


if __name__ == "__main__":
    main()
