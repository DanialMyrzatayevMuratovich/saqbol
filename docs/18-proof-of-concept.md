# 18. Proof of Concept: Disguised Scam Texts

**Risk.** The main promise of SaqBol is to find scams. A fraudster can avoid the model by changing a few letters (BUG-01).
**Question.** Can the disguise be removed before classification without new false alarms?

## How to run

```bash
cd saqbol-ml
python -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt
python -m pytest -q
PYTHONPATH=. python training/evaluate_robustness.py
```

Code: `app/classifier/normalize.py`. Tests: `tests/test_normalize.py`, 16 cases. Six of them fail on the old code.

## Measurement

Data: `data/train.csv`, 2,248 rows. Every message is classified by a model that did not see its template family
(5 folds, grouped by template). Recall is the share of scams with the verdict Scam.

| Group | Text | Scams | Recall before | Recall after | 95% interval after | False positive rate after |
| --- | --- | --- | --- | --- | --- | --- |
| all rows | original text | 997 | 0.799 | 0.806 | 0.78–0.83 | 0.000 |
| all rows | look-alike letters, all | 997 | 0.720 | 0.795 | 0.77–0.82 | 0.000 |
| all rows | look-alike letters, 30% | 997 | 0.688 | 0.805 | 0.78–0.83 | 0.000 |
| all rows | invisible characters | 997 | 0.365 | 0.806 | 0.78–0.83 | 0.000 |
| all rows | 0 instead of o | 997 | 0.754 | 0.806 | 0.78–0.83 | 0.000 |
| non-template rows | original text | 47 | 0.511 | 0.511 | 0.37–0.65 | 0.000 |
| non-template rows | look-alike letters, all | 47 | 0.043 | 0.511 | 0.37–0.65 | 0.000 |
| non-template rows | look-alike letters, 30% | 47 | 0.085 | 0.511 | 0.37–0.65 | 0.000 |
| non-template rows | invisible characters | 47 | 0.021 | 0.511 | 0.37–0.65 | 0.000 |
| non-template rows | 0 instead of o | 47 | 0.191 | 0.511 | 0.37–0.65 | 0.000 |

## What it shows and what it does not show

- The disguise almost stops working: the result on changed text is close to the result on the original text.
- No new false alarms appeared on this data.
- The recall itself is still low, 0.511 on the 47 scams that are not made from templates. This is the next risk (R2).
- The corpus has no confirmed real SMS, so these numbers compare two versions of the code. They are not the quality in real life.
- The next step is the same script on the first 50 real SMS (SAQ-50).
