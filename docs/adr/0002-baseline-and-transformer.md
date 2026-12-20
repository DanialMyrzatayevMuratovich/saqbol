# ADR 0002. Simple model now, XLM-RoBERTa only if it is better

**Status:** accepted, October 2026. **Requirements:** NFR-1, NFR-2, NFR-3, FR-3.

## Context
Recall for scams must be at least 0.90. There is no closed test set of real SMS yet. The user must see the reason of a verdict.

## Options
| Option | Pros | Cons |
|---|---|---|
| **A. TF-IDF, Logistic Regression and rules** | Fast, honest explanation, works with little data | Does not understand the meaning |
| **B. Fine-tuned XLM-RoBERTa** | Better for Kazakh and Russian in the literature | Needs a GPU for training; slower; harder to explain |
| C. LLM through an API | No training | Private messages go to another company; price; delay |

## Decision
A works in the product and is the baseline. B is trained in sprint S2 (stop after 14 hours of work or on 17 January) and replaces A
only if it meets the success criterion of [09 §9.4](../09-verification-plan.md#94-ml-experiment-protocol) on the same closed test set
(recall >= 0.90 at FPR <= 0.10 and its recall interval lies above the interval of A) and a check still takes less than 1 second.
Only templates and anonymised texts are uploaded to Colab; the closed test set of real SMS is evaluated locally.
C is rejected because of privacy.

## Consequences
- The product does not depend on the training.
- Two models must be compared on one test set; the protocol is fixed before the experiment ([09](../09-verification-plan.md#94-ml-experiment-protocol)).
- If there are few real SMS, the difference can be inside the confidence interval. Then A stays.
