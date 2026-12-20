# 16. Project Plan

Part of Danial Myrzatayev, weeks 3–10 of the course. Weeks are counted from 7 December 2026 without a break;
the dates move if the university has holidays.

## 16.1 Estimate

Each task has an optimistic (O), most likely (M) and pessimistic (P) estimate in hours.
Expected time is `(O + 4M + P) / 6`.

- Expected total: **128.5 h**, standard deviation 5.0 h.
- Capacity: 150 h for the course minus 20 h used for PA1 = 130 h. Reserve: 1.5 h.
- The reserve is small. If a sprint is late, *Should* tasks are dropped first.
- Chance to finish within 130 h: about 62% (normal approximation, (130 - 128.5) / 5.0 = 0.30 standard deviations).
- Training of XLM-RoBERTa has a stop rule: 14 hours of work or 17 January, whatever comes first. Then the better model on the validation split stays.
- Outside the 150 hours: the AI-SANA Program 2 certificate, which is needed for admission to the final exam. Registered; the course starts on
  21 December 2026; the PDF is uploaded 3 days before the exam (risk R13).
- Cost of the work: 150 h × 1,250 ₸ = 187,500 ₸. The rate is a planning assumption: the median expectation of
  IT specialists with less than a year of experience is 207,711 ₸ a month (hh.kz data, 2026), about 168 hours.

## 16.2 Sprints

### S1, weeks 3–4, 21 Dec – 3 Jan

Goal: The riskiest part is tested, the design is agreed. Result: PA2, tag pa2.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| Restore disguised letters (BUG-01), proof of concept | 4 | 6 | 10 | 6.3 | — |
| Number reputation by different users (BUG-02, BUG-05) | 4 | 6 | 10 | 6.3 | — |
| Review comments in PR #21, #23, #25, merge of #22, #24 | 4 | 6 | 12 | 6.7 | Review by Asylbek |
| Text and its translation in one fold (PR #14) | 3 | 5 | 9 | 5.3 | — |
| PA2 documents | 4 | 5 | 8 | 5.3 | Review by the supervisor |
| **Total** |  |  |  | **30.0** |  |

### S2, weeks 5–6, 4 – 17 Jan

Goal: Working MVP, better result on real SMS, trained XLM-RoBERTa. Result: MTR, PA3, release v0.3.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| Links, .kz and new rules after the first check on real messages (BUG-16, BUG-17) | 4 | 6 | 12 | 6.7 | — |
| Record of consent and deletion of data (NFR-12, NFR-13) | 2 | 4 | 6 | 4.0 | — |
| Training of XLM-RoBERTa and comparison with the baseline, stop after 14 h or on 17 January | 8 | 13 | 24 | 14.0 | SAQ-17, GPU in Colab |
| Demonstration of the MVP for MTR | 5 | 7 | 10 | 7.2 | S1 is finished |
| Fixed Flutter version in CI | 2 | 3 | 4 | 3.0 | — |
| Release v0.3 and PA3 | 3 | 4 | 6 | 4.2 | Tasks above |
| **Total** |  |  |  | **39.0** |  |

### S3, weeks 7–8, 18 – 31 Jan

Goal: Final evaluation on the closed test set, security checks. Result: PA4, tag pa4.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| Closed test set of real SMS and final evaluation | 8 | 12 | 20 | 12.7 | Real SMS |
| Input checks: phone, password, spaces, IDs (BUG-04, 06, 07, 11–13) | 3 | 5 | 8 | 5.2 | — |
| Security checks by OWASP Top 10 and of dependencies | 4 | 6 | 9 | 6.2 | — |
| Fixes after the evaluation | 2 | 3 | 6 | 3.3 | Evaluation |
| PA4 report | 4 | 5 | 7 | 5.2 | Tasks above |
| **Total** |  |  |  | **32.5** |  |

### S4, weeks 9–10, 1 – 14 Feb

Goal: Deployment, documents, defence. Result: ETR, release v1.0.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| TLS and domain for the demo server, /metrics closed on the proxy | 3 | 5 | 10 | 5.5 | Access to a server |
| Latency on the demo server | 2 | 4 | 7 | 4.2 | TLS and domain |
| Deployment and installation from a clean copy | 3 | 5 | 8 | 5.2 | SAQ-29 |
| Final documents for ETR | 5 | 7 | 10 | 7.2 | PA4 |
| Rehearsal of the defence | 4 | 5 | 6 | 5.0 | — |
| **Total** |  |  |  | **27.0** |  |


## 16.3 Rules

- Plan and fact are compared at the end of every week; the numbers go to PA4.
- A task is done when its acceptance test passes and the pull request is merged.
- A pull request is reviewed within two days.
