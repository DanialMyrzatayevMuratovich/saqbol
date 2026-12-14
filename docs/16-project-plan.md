# 16. Project Plan

Part of Danial Myrzatayev, weeks 3–10 of the course. Weeks are counted from 7 December 2026 without a break;
the dates move if the university has holidays.

## 16.1 Estimate

Each task has an optimistic (O), most likely (M) and pessimistic (P) estimate in hours.
Expected time is `(O + 4M + P) / 6`.

- Expected total: **128.5 h**, standard deviation 5.0 h.
- Capacity: 150 h for the course minus 20 h used for PA1 = 130 h. Reserve: 1.5 h.
- The reserve is small. If a sprint is late, *Should* tasks are dropped first.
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
| PA2 documents | 4 | 5 | 8 | 5.3 | Comments of the supervisor |
| **Total** |  |  |  | **30.0** |  |

### S2, weeks 5–6, 4 – 17 Jan

Goal: Working MVP, better result on real SMS, trained XLM-RoBERTa. Result: MTR, PA3, release v0.3.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| Links, .kz and new rules after the first check on real messages (BUG-16, BUG-17) | 4 | 6 | 12 | 6.7 | — |
| Repeated check on 50 real SMS | 2 | 4 | 6 | 4.0 | 50 real SMS |
| Training of XLM-RoBERTa and comparison with the baseline | 8 | 13 | 24 | 14.0 | SAQ-17, GPU in Colab |
| Demonstration of the MVP for MTR | 5 | 7 | 10 | 7.2 | S1 is finished |
| Input checks: phone, password, spaces, IDs (BUG-04, 06, 07, 11–13) | 3 | 5 | 8 | 5.2 | — |
| TLS and domain for the demo server | 3 | 5 | 10 | 5.5 | Access to a server |
| Fixed Flutter version in CI | 2 | 3 | 4 | 3.0 | — |
| Release v0.3 and PA3 | 3 | 4 | 6 | 4.2 | Tasks above |
| **Total** |  |  |  | **49.7** |  |

### S3, weeks 7–8, 18 – 31 Jan

Goal: Final evaluation on the closed test set, security checks. Result: PA4, tag pa4.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| Closed test set of real SMS and final evaluation | 8 | 12 | 20 | 12.7 | Real SMS |
| Latency on the demo server | 2 | 4 | 7 | 4.2 | SAQ-29 |
| Security checks by OWASP Top 10 and of dependencies | 4 | 6 | 9 | 6.2 | — |
| Fixes after the evaluation | 2 | 3 | 6 | 3.3 | Evaluation |
| PA4 report | 4 | 5 | 7 | 5.2 | Tasks above |
| **Total** |  |  |  | **31.5** |  |

### S4, weeks 9–10, 1 – 14 Feb

Goal: Deployment, documents, defence. Result: ETR, release v1.0.

| Task | O | M | P | Expected, h | Depends on |
| --- | --- | --- | --- | --- | --- |
| Deployment and installation from a clean copy | 3 | 5 | 8 | 5.2 | SAQ-29 |
| Final documents for ETR | 5 | 7 | 10 | 7.2 | PA4 |
| Rehearsal of the defence | 4 | 5 | 6 | 5.0 | — |
| **Total** |  |  |  | **17.3** |  |


## 16.3 Rules

- Plan and fact are compared at the end of every week; the numbers go to PA4.
- A task is done when its acceptance test passes and the pull request is merged.
- A pull request is reviewed within two days.
