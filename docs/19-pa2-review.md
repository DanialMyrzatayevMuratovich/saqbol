# 19. Reviews of PA2

## 19.1 Supervisor

Zh. N. Sarsenova saw the working application in December 2026. Her feedback was positive: she liked the application and had no
comments or change requests. Recorded by Danial Myrzatayev on 20 December 2026.

The national requirements in [15-standards-check.md](15-standards-check.md#153-national-requirements) were prepared by the team.
We will confirm the list with the supervisor at the next meeting.

## 19.2 Internal review of the draft

Because there were no comments, I checked the draft of PA2 myself with the help of an AI assistant (Claude in Claude Code,
see [ai-log.md](ai-log.md)). The assistant listed the gaps; each point was checked against the code, the test results or the text of the law.

| No. | Gap | What was done | Where |
|---|---|---|---|
| 1 | NFR-2 had one limit for false alarms, but the first check showed 11 of 16 normal messages as Scam or Suspicious | Second limit: Scam or Suspicious on normal SMS <= 0.20 | NFR-2 in [06](06-requirements.md), [14](14-acceptance-and-backlog.md) |
| 2 | Some states did not match the tests (FR-3, FR-12) or the code (FR-4, FR-12, FR-15, FR-18) | States corrected. docs/06 shows the state of the code, docs/14 the test results | [06](06-requirements.md), [14](14-acceptance-and-backlog.md) |
| 3 | TLS was a Should task, but NFR-3 is Must | The TLS task is Must, sprint S4 | [16](16-project-plan.md) |
| 4 | No requirement for deletion of data and for a proof of consent (Law No. 94-V, Articles 8, 18, 25) | NFR-12 and NFR-13. The table `consents` is planned; the API has no deletion (checked) | [06](06-requirements.md), diagram 09 |
| 5 | ADR 0002 used a limit of +0.05 that is not in the protocol, and real texts could go to Colab | The criterion of §9.4 is used; only templates and anonymised texts go to Colab | [ADR 0002](adr/0002-baseline-and-transformer.md) |
| 6 | `/metrics` is open on the same port as the API (`internal/httpserver/server.go`) | It will be closed on the proxy in S4, risk R14 | [07](07-architecture.md), [17](17-risk-register.md) |
| 7 | Sprint S2 had 49.7 hours, much more than the other sprints | Input checks moved to S3, TLS and latency to S4, consent and deletion replace the repeated check. Now 30 / 39 / 32.5 / 27 hours, chance to fit about 62% | [16](16-project-plan.md) |
| 8 | 500 real SMS during the course is not realistic | 150 new SMS, at least 60 scams, by 17 January; 500 for the diploma; the 29 messages of the first check are not in the closed test set | [09 §9.4](09-verification-plan.md#94-ml-experiment-protocol), [16](16-project-plan.md) |
| 9 | Training of XLM-RoBERTa had no limit | Stop after 14 hours of work or on 17 January | [16](16-project-plan.md), [ADR 0002](adr/0002-baseline-and-transformer.md) |
| 10 | The AI-SANA certificate, needed for the final exam, was not in the plan | Registered, the course starts on 21 December; risk R13 | [16](16-project-plan.md), [17](17-risk-register.md) |
