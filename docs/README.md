# SaqBol documentation

Read the [implementation and evidence status](implementation-evidence.md) before presenting
capability or evaluation claims. It distinguishes the reviewed `main` baseline from unmerged
ML/mobile work, Kazakh text processing from speech recognition, and course/seed examples from
authenticated received SMS. Three informal user conversations are recorded; structured interviews
and client agreement are still pending. Written supervisor feedback was supplied and recorded on
24 October 2026; see the [review and response log](11-supervisor-feedback.md).

| # | Document | Contents |
|---|---|---|
| 1 | [Project proposal](01-project-proposal.md) | Title, team, problem, users, aim, objectives, outcomes, scope, status |
| 2 | [Evidence of relevance](02-relevance-evidence.md) | Statistics for Kazakhstan, data analysis, interviews, verified findings vs assumptions |
| 3 | [Literature review](03-literature-review.md) | 25 sources, analysis table, critical review, gaps |
| 4 | [Existing systems comparison](04-existing-systems-comparison.md) | 5 systems × 10 criteria, with evidence |
| 5 | [Technology comparison](05-technology-comparison.md) | 7 key decisions with alternatives |
| 6 | [Requirements](06-requirements.md) | Functional and non-functional requirements with acceptance criteria and status |
| 7 | [Architecture](07-architecture.md) | Context, use case, component, sequence and data diagrams; decisions; alignment |
| 8 | [Prototype](08-prototype.md) | Screens, API examples, how to run |
| 9 | [Verification and evaluation plan](09-verification-plan.md) | Test levels, current baseline, ML protocol, call and usability evaluation |
| 10 | [Project management and risks](10-project-management.md) | Roles, workflow, milestones, task plan, risks, dependencies |
| 11 | [Supervisor feedback](11-supervisor-feedback.md) | Review log |
| 12 | [Dataset card and labelling guideline](12-dataset-card.md) | Data sources and licences, composition, what "real" means, labels, annotation and agreement |
| 13 | [Course charter](13-course-charter.md) | Prior-work snapshot, MVP, research questions, success criteria |
| 14 | [Acceptance tests and backlog](14-acceptance-and-backlog.md) | Requirement → test → result, prioritised backlog |
| 15 | [Standards check](15-standards-check.md) | ISO 29148, ISO 42010, national requirements |
| 16 | [Project plan](16-project-plan.md) | Effort estimate, sprints |
| 17 | [Risk register](17-risk-register.md) | Probability, impact, cost, owner, response |
| 18 | [Proof of concept](18-proof-of-concept.md) | Disguised scam texts, tests and measurement |
| 19 | [Reviews of PA2](19-pa2-review.md) | Supervisor feedback, internal review of the draft |
| 20 | [MTR progress](20-mtr-progress.md) | Tests, hours, earned value, burndown, revised scope, risks |
| | [Architecture decisions](adr/README.md) | Three ADRs |
| | [API reference](api.md) | Every endpoint: request, answer, errors; the call WebSocket |
| | [Dependencies and licences](licenses.md) | Direct dependencies of the four apps, data and services |
| | [Agent tooling](agents.md) | Shared AI-agent skills, hooks, pipeline runner and mailbox |
| | [AI log](ai-log.md) | AI tools, purposes and key prompts |

Diagram sources: [`diagrams/src/`](../diagrams/src) · exports: [`diagrams/export/`](../diagrams/export)

Review evidence: [22 October 2026 pre-defense review](reviews/2026-10-22-pre-defense-review.md)
(published PR reviews, actual checks, and unresolved submission dependencies; SAQ-13) ·
[pre-defense 1 commission feedback and our response](reviews/2026-12-22-pre-defense-1-commission.md).

`SaqBol_TZ.md` in the repository root is the original specification draft (in Russian, July 2026).
Where it differs from these documents (for example NestJS vs Go), these documents describe the
current state.
