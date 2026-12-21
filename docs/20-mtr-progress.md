# 20. MTR: Progress Report

Part of Danial Myrzatayev. State on 20 December 2026. Course plan: [16-project-plan.md](16-project-plan.md), risks: [17-risk-register.md](17-risk-register.md).

## 20.1 Core scenario

The demonstrated scenario: consent, registration, a check of an SMS, the verdict with the category, the marked words and the advice,
feedback on the verdict, the history and the admin panel. It runs from the repository with `docker compose up` and the Android emulator.
The same scam text with look-alike Latin letters now gets Scam 94% instead of Safe 32% (proof of concept, PR #45).

Requirements of the course MVP (27, without "Must, after the MVP" and "Could"): 10 pass, 8 work partly, 9 are not done yet
([14-acceptance-and-backlog.md](14-acceptance-and-backlog.md)). So 18 of 27 (67%) work at least partly.

## 20.2 Test results, 20 December 2026

| Tests | Result | Where |
|---|---|---|
| ML service, pytest | 22 of 22 pass | `saqbol-ml/tests` |
| Backend, go test | 10 of 10 pass | `saqbol-backend/internal/*` |
| Mobile, flutter test | 45 of 45 pass | `saqbol-mobile/test` |
| Web, vitest | pass in CI | `saqbol-web/src/lib/*.test.ts` |
| Smoke suite on a local copy of `main` (`4697bd0`) | 8 of 8 pass | course test suite SM-1 |
| Mobile test cases on the emulator | 6 of 7 pass, TC-45 fails (BUG-10) | course test cases TC-41 - TC-47 |
| CI on GitHub | backend, ml and web pass; mobile fails since 15 December because Flutter is not pinned, fix in PR #44 | GitHub Actions |

## 20.3 Progress against the plan

Hours are recorded by the student; the numbers before 20 December are estimates from memory.

| Date | Work | Plan task | Hours |
|---|---|---|---|
| 7-14 Dec | PA1: report, check and retest (content was ready before the pre-defence on 24 October) | outside S1-S4 | 7.5 |
| 18 Dec | Meeting with the supervisor | PA2 documents | 2 |
| 14-20 Dec | Own SMS, documents and proof of concept | PA2 documents, proof of concept | 8 |
| 14-20 Dec | Methods and collection of datasets | outside the plan | 4 |
| | **Total** | | **21.5** |

Earned value for sprints S1-S4 (128.5 planned hours), rate 1,250 KZT per hour:

| Measure | Hours | KZT |
|---|---|---|
| PV, planned work by 20 December (S1 starts on 21 December) | 0 | 0 |
| EV, planned hours of the finished tasks (proof of concept 6.3 h, PA2 documents 5.3 h) | 11.7 | 14,625 |
| AC, actual hours on these tasks | 10 | 12,500 |
| SV = EV - PV | +11.7, ahead | +14,625 |
| CV = EV - AC | +1.7 | +2,125 |
| CV with the 4 hours outside the plan | -2.3 | -2,875 |

Velocity: 11.7 planned hours were finished in week 2, before sprint S1. The plan needs about 16 hours a week. If nothing else is
finished by the MTR on 27 December, the planned value for week 3 is 15 hours and SV becomes -3.3 hours.

![Burndown](img/mtr-burndown.png)

**Budget.** The course has 150 hours. PA1 took 7.5 hours instead of the 20 hours assumed in the plan. Spent so far: 21.5 hours.
Planned work left: 116.8 hours. Estimate at completion: 138.3 hours, so the reserve grew from 1.5 to 11.7 hours.

**Revised scope** (after the review of the draft on 20 December, [19-pa2-review.md](19-pa2-review.md)): input checks moved to S3,
TLS and the latency measurement to S4; consent records and deletion of data (NFR-12, NFR-13) were added to S2; the course target for
real SMS is 150 new messages with 60 scams by 17 January; training of XLM-RoBERTa stops after 14 hours or on 17 January.
Analysis of calls stays outside the course MVP. The MTR moved from week 5 to 27 December, so the demonstration uses the state of sprint S1.

## 20.4 Repository and task board

- Pull requests merged: 28 by Danial Myrzatayev, 6 by Asylbek Abdibay. Tags: `pa1`, `pa2`, `mtr`.
- Open: #46 (PA2 documents) waits for a new approval after its base changed to `main`; #41-#44 wait for a review;
  #18, #21, #23, #28 and #37 have requested changes.
- Task board: https://saqbol.youtrack.cloud/issues/SAQ, every task has a responsible person and a priority.

## 20.5 Risks, state on 20 December 2026

The full register is in [17-risk-register.md](17-risk-register.md). Changes since 14 December:

| ID | Risk | State |
|---|---|---|
| R1 | Too few real SMS | Open. Target changed to 150 by 17 January; 20 own SMS and 9 published scams so far |
| R2 | Recall below 0.90 on real SMS | Open. Disguised letters are fixed (PR #45); 0 of 9 real scams get Scam, 8 get Suspicious |
| R10 | Pull requests wait for a review | Happening: 10 open pull requests. Response: reviews within two days, small pull requests |
| R11 | Tasks take more time than planned | Lower: the reserve grew to 11.7 hours |
| R13 | AI-SANA certificate not ready | Lower: registered, the course starts on 21 December |
| R14 | /metrics open on the public port | Open, closed on the proxy in S4 |
