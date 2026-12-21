# 15. Standards Check

The check covers selected requirements and views. We use the guidance, we do not claim conformity.

## 15.1 ISO/IEC/IEEE 29148, requirements

| Characteristic | Example | Result |
|---|---|---|
| Unambiguous | FR-1: exact limits 0.45 and 0.80 | Good |
| Verifiable | NFR-2: recall ≥ 0.90, FPR ≤ 0.10 on a closed test set | Good |
| Verifiable | NFR-6: "Android-only features degrade gracefully on iOS" | Weak. New criterion: on iOS the app starts, and functions that are not available are hidden |
| Singular | FR-3: highlights triggers **and** gives advice | Two actions in one requirement. They are tested separately in AT-03 |
| Feasible | FR-10: Kazakh speech recognition | Not proved. It is outside the MVP until a check on real phones |
| Traceable | Every requirement has a source and an acceptance test | [14-acceptance-and-backlog.md](14-acceptance-and-backlog.md) |

## 15.2 ISO/IEC/IEEE 42010, architecture

| Stakeholder | Concern | View |
|---|---|---|
| User | What the app does, is it private | Use case, system context |
| Developers | Parts and connections | Component, sequence, data model |
| Administrator | Where it works, what is open to the Internet | Deployment. This view was missing and was added |
| Supervisor, committee | Why these decisions | [ADR](adr/README.md) |

Consistency between views: names of services are the same in the component and deployment diagrams; every entity of the data model
belongs to one backend module ([07-architecture.md](07-architecture.md#78-alignment-check)).

## 15.3 National requirements

**To be confirmed with the supervisor.**

| Source | What it means for SaqBol | State |
|---|---|---|
| Law No. 94-V "On Personal Data and Their Protection", 21 May 2013 | Consent before collection; personal data is stored in Kazakhstan (Article 12) | Consent screen works. The location of the demo server must be checked |
| Law "On Artificial Intelligence", in force since 18 January 2026 | Users are informed that a service uses AI and have the right to know about automated processing | The app does not say it clearly. New requirement NFR-11 |

**NFR-11 (Must).** The app tells the user that the verdict is made automatically by AI and can be wrong.
Criterion: the text is on the consent screen and on every verdict card, in Kazakh and Russian.
