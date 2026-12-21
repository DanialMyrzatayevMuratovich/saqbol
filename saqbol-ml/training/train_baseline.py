import csv
import json
import os
import sys
from datetime import datetime, timezone

import joblib
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report
from sklearn.model_selection import GroupKFold, cross_val_predict
from sklearn.pipeline import Pipeline

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

from app.classifier.links import typed_text  # noqa: E402
# template_of is re-exported: evaluate_real.py and the tests import it from here.
from families import template_families, template_of  # noqa: E402,F401

DATA_PATH = os.getenv("SEED_DATA", "data/train.csv")
MODEL_DIR = os.getenv("MODEL_DIR", "models")
MODEL_VERSION = os.getenv("MODEL_VERSION", "baseline-tfidf-logreg-v1")


def load_dataset(path: str) -> tuple[list[str], list[int], list[str]]:
    texts: list[str] = []
    labels: list[int] = []
    originals: list[str] = []
    families: list[str] = []
    with open(path, encoding="utf-8") as handle:
        reader = csv.DictReader(handle)
        for row in reader:
            texts.append(row["text"])
            # Binary task: scam vs the rest. The `suspicious` rows land on 0 and
            # surface through the mid probability band, which is where the
            # service's SUSPICIOUS_THRESHOLD picks them up.
            labels.append(1 if row["label"] == "scam" else 0)
            originals.append(row.get("translated_from") or "")
            families.append(row.get("family") or "")
    # Grouping only by the original's template let 99 English template families
    # (839 rows) span folds; keeping only the first parent of a deduplicated
    # English sentence let 28 original/translation pairs span folds. The
    # `family` column written by merge_datasets.py closes the second gap.
    return texts, labels, template_families(texts, originals, families)


def build_pipeline() -> Pipeline:
    return Pipeline(
        steps=[
            # typed_text lower-cases the text and replaces every link with the token
            # of its kind (official, look-alike, shortener, other) plus the words of
            # a look-alike or unknown host. The service imports the same function
            # when it loads the saved model.
            ("tfidf", TfidfVectorizer(preprocessor=typed_text, ngram_range=(1, 2), min_df=1, sublinear_tf=True)),
            ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
        ]
    )


def main() -> None:
    texts, labels, groups = load_dataset(DATA_PATH)
    pipeline = build_pipeline()

    predictions = cross_val_predict(
        pipeline, texts, labels, cv=GroupKFold(n_splits=5), groups=groups
    )
    report = classification_report(
        labels, predictions, target_names=["safe", "scam"], output_dict=True, zero_division=0
    )
    print(classification_report(labels, predictions, target_names=["safe", "scam"], zero_division=0))

    pipeline.fit(texts, labels)

    os.makedirs(MODEL_DIR, exist_ok=True)
    joblib.dump(pipeline, os.path.join(MODEL_DIR, "baseline.joblib"))

    metadata = {
        "model_version": MODEL_VERSION,
        "trained_at": datetime.now(timezone.utc).isoformat(),
        "samples": len(texts),
        "templates": len(set(groups)),
        "metrics": {
            "scam_precision": report["scam"]["precision"],
            "scam_recall": report["scam"]["recall"],
            "scam_f1": report["scam"]["f1-score"],
        },
    }
    with open(os.path.join(MODEL_DIR, "baseline.json"), "w", encoding="utf-8") as handle:
        json.dump(metadata, handle, ensure_ascii=False, indent=2)

    print(f"saved model to {MODEL_DIR}/baseline.joblib")


if __name__ == "__main__":
    main()
