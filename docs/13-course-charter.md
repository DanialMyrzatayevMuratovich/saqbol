# 13. Course Charter (Capstone Project, 2026)

The problem, users, aim and objectives are in the [proposal](01-project-proposal.md). This page fixes
the starting point of the course, the MVP and the success criteria.

## 13.1 Prior-work snapshot

Starting point: tag `pre-defense-1`, 24 October 2026.

| Part | Ready before the course | Not ready |
|---|---|---|
| Backend | Auth, SMS check, feedback, history, admin, call stream | Integration tests (PR #21), limit per user (PR #24) |
| ML | TF-IDF + LogReg with rules, 2,248 training rows (2,020 from templates) | XLM-RoBERTa is not trained; no test set of real received SMS |
| Mobile, web | Working prototypes | Checks on a real phone; Kazakh speech |
| Documents | `docs/01`–`docs/11` | This charter, AI log |

During the course: on 13 December 2026 the `main` branch (`8f78a48`) was tested on a local copy,
49 test cases, 36 passed, 15 defects found, 3 of them High.

## 13.2 Responsibilities

Danial Myrzatayev: backend, ML service and experiments, infrastructure, documents.
Asylbek Abdibay: mobile app, web dashboard, user research, real messages, device tests.

## 13.3 MVP

The supervisor has seen the MVP and has no objections (December 2026).

| In the MVP | After the MVP, if there is time | Out of scope |
|---|---|---|
| Manual SMS check (KZ, RU, mixed): verdict, category, marked words, advice | Automatic check of new SMS on a real phone | Blocking of calls and messages |
| Registration, consent, history, feedback | Call analysis in Russian on a real phone | Recording of calls |
| Web dashboard | Sharing a text from other apps | Voice deepfake detection |
| Baseline and XLM-RoBERTa compared on real messages | Kazakh speech recognition | Integration with WhatsApp and Telegram |
| Fixes for the three High defects | iOS SMS filter, push notifications | Integration with banks and operators |

## 13.4 Research questions

1. How much better does a fine-tuned multilingual model find fraud SMS in Kazakh, Russian and mixed
   texts than classical models, if both are tested only on real received messages?
2. How much does the result fall when a model trained on templates and translations meets real messages?

Baseline: TF-IDF + Logistic Regression + rules. Main metric: recall (scam); limit: false positive rate.
Protocol: [verification plan](09-verification-plan.md).

## 13.5 Success criteria

| ID | Criterion | Target | How to check | State on 14 December 2026 |
|---|---|---|---|---|
| S1 | Detection quality | Recall ≥ 0.90, FPR ≤ 0.10 | Frozen test set of real SMS | Not measured on real SMS |
| S2 | Real data | ≥ 500 messages, ≥ 150 scams | Provenance table | 0 confirmed |
| S3 | Model comparison | 4 models on one test set with 95% CI | Script and report | XLM-R is not trained |
| S4 | Speed | 95% of SMS checks < 1 s on the demo server | 100 requests | Local only: 95% within 0.12 s with 50 users |
| S5 | Main functions | All *Must* requirements of the MVP pass | Test report linked to requirements | 36 of 49 test cases pass |
| S6 | Defects | No open High defects | Task board, regression tests | 3 open |
| S7 | Users | ≥ 5 participants, SUS ≥ 68 | Usability test | 3 informal conversations |
| S8 | Repeatable start | Clean clone starts with one command | 10 smoke tests | 10 of 10 pass |

Main risk: S2. If fewer messages are collected, the real number and wide intervals are reported;
synthetic texts are never added to the test set.
