# 14. Acceptance Tests and Backlog

Requirements and criteria: [06-requirements.md](06-requirements.md). This page links every requirement to
an acceptance test and puts the open work in order. `TC-nn` are the test cases run on 13 December 2026 on a
local copy of `main` at `8f78a48`.

"Must, after the MVP" means: needed for the aim of the diploma, but not in the
[MVP of the course](13-course-charter.md#133-mvp).

## 14.1 Traceability

| Requirement | Priority | Short text | Acceptance test | Test cases | State on 20 December 2026 |
| --- | --- | --- | --- | --- | --- |
| FR-1 | Must | Verdict and probability for an SMS | AT-01 | TC-11–TC-15, test_normalize.py | Pass |
| FR-2 | Must | Fraud category | AT-02 | TC-11, TC-13 | Partly: 2 of 6 categories checked |
| FR-3 | Must | Marked words and advice | AT-03 | TC-42, test_normalize.py | Partly: real messages 6 and 7 got Scam without marked words |
| FR-4 | Must | Reputation of a number | AT-04 | TC-27, TC-29, TC-30 | Pass after SAQ-109 (PR #53, end-to-end 22 December) |
| FR-5 | Must | Paste or share a message | AT-05 | TC-16, TC-42, TC-45 | Partly: no sharing, BUG-10 |
| FR-6 | Should | Check of SMS on the phone (Android) | AT-06 | TC-24 | Partly: only the API |
| FR-7 | Could | SMS filter for iOS | AT-07 | — | Not started |
| FR-8 | Must | Feedback on a verdict | AT-08 | TC-27, TC-28, TC-31 | Pass, BUG-12 is Low |
| FR-9 | Must, after the MVP | Live analysis of a call | AT-09 | Connection without a token | Not run |
| FR-10 | Must, after the MVP | Speech to text | AT-10 | Test on a phone | Code: `kk_KZ` when the phone offers it (SAQ-111); phone test pending |
| FR-11 | Must, after the MVP | Window of the last 600 characters | AT-11 | Unit test | Not run |
| FR-12 | Must, after the MVP | Alert from p ≥ 0.80 | AT-12 | TC-25, TC-26 | Partly: API passes, screen and vibration not checked |
| FR-13 | Should | Analysis of a ready transcript | AT-13 | TC-25, TC-26 | Pass |
| FR-14 | Must, after the MVP | Saved call sessions | AT-14 | Query to the database | Not run |
| FR-15 | Must | Registration and login | AT-15 | TC-01–TC-10 | Pass after SAQ-110 (PR #54, end-to-end 22 December) |
| FR-16 | Should | History of checks | AT-16 | TC-32–TC-34, TC-47 | Pass for SMS |
| FR-17 | Should | Notifications | AT-17 | Test on a phone | Not run |
| FR-18 | Must | Kazakh and Russian interface | AT-18 | TC-43, strings_test.dart | Pass |
| FR-19 | Must | Web panel for administrators | AT-19 | TC-35–TC-38 | Pass |
| FR-20 | Should | Warning about a dangerous number | AT-20 | Test call | Fix in PR #18; phone test pending |
| FR-21 | Could | Training on feedback | AT-21 | — | Not started |
| NFR-1 | Must | 95% of checks within 1 second | AT-31 | TC-48 | Pass locally: 0.12 s |
| NFR-2 | Must | Recall ≥ 0.90; on normal SMS: Scam ≤ 0.10, Scam or Suspicious ≤ 0.20 | AT-32 | evaluate_robustness.py, then real SMS | Not met in the first check: 0 of 9 scams; normal: 3 of 16 Scam, 11 of 16 Scam or Suspicious |
| NFR-3 | Must | Consent and protected connection | AT-33 | Consent screen, TLS scan | Partly: consent works, no TLS |
| NFR-4 | Must | Access control and limits | AT-34 | TC-09, TC-28, TC-33, TC-49 | Pass |
| NFR-5 | Should | Two copies of a service | AT-35 | Load test | Not run |
| NFR-6 | Must | One code for Android and iOS | AT-36 | Build and TC-41 | Partly: Android emulator |
| NFR-7 | Should | Metrics of the service | AT-37 | GET /metrics | Pass |
| NFR-8 | Must | Start with one command | AT-38 | Start from a clean copy | Pass |
| NFR-9 | Should | Tests in CI | AT-39 | GitHub Actions | Partly: mobile job is red |
| NFR-10 | Should | Usability, SUS ≥ 68 | AT-40 | Test with 5 people | Not run |
| NFR-11 | Must | The user knows that the verdict is automatic and can be wrong | AT-41 | Text on the card and the consent screen | Assigned: SAQ-124 |
| NFR-12 | Must | The user can delete messages and the account; data is kept for a fixed time | AT-42 | API test of deletion | Pass: integration tests (SAQ-107) |
| NFR-13 | Must | The server keeps a record of the consent: user, time, version of the text | AT-43 | Query to the table consents | Pass: integration tests (SAQ-107) |

NFR-11 is new, see [standards check](15-standards-check.md). NFR-12 and NFR-13 were added on 20 December 2026 after the review of the draft ([19-pa2-review.md](19-pa2-review.md)).

## 14.2 Backlog, Danial Myrzatayev

| No. | Sprint | Priority | Task | Requirement | YouTrack |
| --- | --- | --- | --- | --- | --- |
| 1 | S1 | Must | Restore disguised letters (BUG-01), proof of concept | FR-1, NFR-2 | SAQ-100 |
| 2 | S1 | Must | Number reputation by different users (BUG-02, BUG-05) | FR-4, FR-8 | SAQ-109 (PR #53) |
| 3 | S1 | Must | Review comments in PR #21, #23, #25, merge of #22, #24 | NFR-1, NFR-4 | SAQ-20, 24, 26, 34, 82 |
| 4 | S1 | Must | Text and its translation in one fold (PR #14) | NFR-2 | SAQ-17 |
| 5 | S1 | Must | PA2 documents | — | New task |
| 6 | S2 | Must | Links, .kz and new rules after the first check on real messages (BUG-16, BUG-17) | FR-1, NFR-2 | SAQ-108 |
| 7 | S2 | Must | Record of consent and deletion of data (NFR-12, NFR-13) | NFR-3, NFR-12, NFR-13 | New task |
| 8 | S2 | Must | Training of XLM-RoBERTa and comparison with the baseline, stop after 14 h or on 17 January | NFR-2 | SAQ-21 |
| 9 | S2 | Must | Demonstration of the MVP for MTR | All Must | New task |
| 10 | S2 | Should | Fixed Flutter version in CI | NFR-9 | New task |
| 11 | S2 | Must | Release v0.3 and PA3 | NFR-8 | New task |
| 12 | S3 | Must | Closed test set of real SMS and final evaluation | NFR-2 | SAQ-19, 22 |
| 13 | S3 | Should | Input checks: phone, password, spaces, IDs (BUG-04, 06, 07, 11–13) | FR-15, NFR-4 | SAQ-110 (PR #54) |
| 14 | S3 | Must | Security checks by OWASP Top 10 and of dependencies | NFR-4 | New task |
| 15 | S3 | Must | Fixes after the evaluation | All Must | New task |
| 16 | S3 | Must | PA4 report | — | New task |
| 17 | S4 | Must | TLS and domain for the demo server, /metrics closed on the proxy | NFR-3, NFR-4 | SAQ-29 |
| 18 | S4 | Must | Latency on the demo server | NFR-1 | SAQ-24 |
| 19 | S4 | Must | Deployment and installation from a clean copy | NFR-8 | New task |
| 20 | S4 | Must | Final documents for ETR | — | New task |
| 21 | S4 | Must | Rehearsal of the defence | — | New task |

## 14.3 Backlog, Asylbek Abdibay

| No. | Sprint | Priority | Task | Requirement | YouTrack |
| --- | --- | --- | --- | --- | --- |
| 1 | S1 | Must | 150 new real SMS with consent, at least 60 scams, without personal data, by 17 January | NFR-2 | SAQ-50 |
| 2 | S1 | Must | Reviews of the open pull requests | — | SAQ-13 |
| 3 | S1 | Should | Conversations with a relative and a young person | — | SAQ-3 |
| 4 | S2 | Must | Panel: login messages, small screen, verdicts in Russian (BUG-08, 09, 14, 15) | FR-19 | SAQ-115 (done, PR #52), SAQ-116, SAQ-118, SAQ-119 |
| 5 | S2 | Must | Mobile: message about a long text (BUG-10), notice about AI | FR-5, NFR-11 | SAQ-117, SAQ-124 |
| 6 | S2 | Must | Tests of the MVP on a real Android phone | NFR-6 | SAQ-46, 65 |
| 7 | S3 | Must | Second labelling of 20% of the messages (Cohen's kappa) | NFR-2 | SAQ-20 |
| 8 | S3 | Should | Usability test with 5 people | NFR-10 | SAQ-30 |
| 9 | S4 | Should | Sharing a text from other applications | FR-5 | SAQ-52 |
