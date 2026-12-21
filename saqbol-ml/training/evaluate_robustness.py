"""Recall under text evasion, before and after normalisation.

Every message is classified by a model that did not see its family: GroupKFold
over the groups train_baseline.load_dataset builds from the template, the
`translated_from` link and the `family` column, so a translation never sits in
another fold than its original. The corpus has no confirmed received SMS, so
the numbers compare two versions of the pipeline and are not real-world recall.
"""
import argparse
import csv
import json
import os
import random
import sys
from math import sqrt
from unittest.mock import patch

from sklearn.model_selection import GroupKFold

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.classifier import BaselineModel, ScamClassifier  # noqa: E402
from app.classifier import pipeline as pipeline_module  # noqa: E402
from app.classifier.base import VERDICT_SCAM  # noqa: E402
from app.classifier.normalize import NormalizedText  # noqa: E402
from training.train_baseline import build_pipeline, load_dataset  # noqa: E402

LOOKALIKE = str.maketrans("асеокрхуіАСЕОКРХУІВМНТ", "aceokpxyiACEOKPXYIBMHT")


def lookalike_all(text: str, rng: random.Random) -> str:
    return text.translate(LOOKALIKE)


def lookalike_part(text: str, rng: random.Random) -> str:
    return "".join(c.translate(LOOKALIKE) if rng.random() < 0.3 else c for c in text)


def zero_width(text: str, rng: random.Random) -> str:
    return " ".join(w[:2] + "\u200b" + w[2:] if len(w) > 3 else w for w in text.split(" "))


def digits(text: str, rng: random.Random) -> str:
    chars = list(text)
    for i in range(1, len(chars) - 1):
        if chars[i] in "оО" and chars[i - 1].isalpha() and chars[i + 1].isalpha():
            chars[i] = "0"
    return "".join(chars)


ATTACKS = {
    "original text": lambda text, rng: text,
    "look-alike letters, all": lookalike_all,
    "look-alike letters, 30%": lookalike_part,
    "invisible characters": zero_width,
    "0 instead of o": digits,
}


def without_normalisation(text: str) -> NormalizedText:
    return NormalizedText(text, list(text), list(range(len(text))))


def wilson(hits: int, total: int) -> tuple[float, float]:
    if not total:
        return 0.0, 0.0
    z, p = 1.96, hits / total
    centre = p + z * z / (2 * total)
    margin = z * sqrt(p * (1 - p) / total + z * z / (4 * total * total))
    return (centre - margin) / (1 + z * z / total), (centre + margin) / (1 + z * z / total)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", default="data/train.csv")
    parser.add_argument("--out", default="experiments/robustness.json")
    args = parser.parse_args()

    with open(args.data, encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    texts, _, groups = load_dataset(args.data)
    labels = [row["label"] == "scam" for row in rows]
    other = [not row["source"].startswith("synthetic") for row in rows]

    flagged = {(attack, fixed): [False] * len(rows) for attack in ATTACKS for fixed in (False, True)}
    for train, test in GroupKFold(n_splits=5).split(texts, labels, groups):
        model = build_pipeline().fit([texts[i] for i in train], [int(labels[i]) for i in train])
        classifier = ScamClassifier(BaselineModel(model), 0.8, 0.45, "robustness")
        for name, attack in ATTACKS.items():
            rng = random.Random(42)
            attacked = {int(i): attack(texts[i], rng) for i in test}
            for fixed in (False, True):
                for i, text in attacked.items():
                    if fixed:
                        verdict = classifier.classify(text).verdict
                    else:
                        with patch.object(pipeline_module, "normalize", without_normalisation):
                            verdict = classifier.classify(text).verdict
                    flagged[name, fixed][i] = verdict == VERDICT_SCAM

    report = []
    for cohort, member in (("all rows", [True] * len(rows)), ("non-template rows", other)):
        scams = [i for i in range(len(rows)) if member[i] and labels[i]]
        rest = [i for i in range(len(rows)) if member[i] and not labels[i]]
        for name in ATTACKS:
            entry = {"cohort": cohort, "attack": name, "scams": len(scams), "other": len(rest)}
            for fixed, key in ((False, "before"), (True, "after")):
                hits = sum(flagged[name, fixed][i] for i in scams)
                false = sum(flagged[name, fixed][i] for i in rest)
                low, high = wilson(hits, len(scams))
                entry[key] = {
                    "recall": round(hits / len(scams), 3),
                    "recall_ci95": [round(low, 3), round(high, 3)],
                    "false_positive_rate": round(false / len(rest), 3),
                }
            report.append(entry)

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(report, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    for e in report:
        print(f"{e['cohort']:18} {e['attack']:26} n={e['scams']:4}  recall {e['before']['recall']:.3f} -> {e['after']['recall']:.3f} {e['after']['recall_ci95']}  FPR {e['before']['false_positive_rate']:.3f} -> {e['after']['false_positive_rate']:.3f}")


if __name__ == "__main__":
    main()
