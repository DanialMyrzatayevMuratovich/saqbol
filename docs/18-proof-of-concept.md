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

## First check on real messages

14 December 2026. 20 messages from a private collection (personal data removed, the texts are not published here) and 9 scam messages
published by media in Kazakhstan and a security blog in 2021–2025. The labels were set before the check.

| Group | Messages | Safe | Suspicious | Scam |
| --- | --- | --- | --- | --- |
| Normal | 16 | 5 | 8 | 3 |
| Suspicious | 4 | 3 | 1 | 0 |
| Scam, published | 9 | 1 | 8 | 0 |

- No real scam got the verdict Scam, 8 of 9 got Suspicious (BUG-17).
- 3 of 16 normal messages were marked as Scam, the goal is 10% or less. One reason: "kz" is in 453 training rows and 383 of them are scams,
  so the model treats every .kz address as dangerous (BUG-16).
- The group is small and five of the nine scams are one scheme. This is a first signal, not the final evaluation.
- The next step is to correct BUG-16 and BUG-17 and to check 150 new real SMS (SAQ-50). The 29 messages of this check are not used in the closed test set.
