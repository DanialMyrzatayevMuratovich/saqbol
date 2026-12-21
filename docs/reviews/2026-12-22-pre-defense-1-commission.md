# Pre-defense 1: commission feedback and our response

**Source:** feedback of commission 8 in the department's pre-defense table (column "Feedback"),
received by the team in December 2026. Recorded by Danial Myrzatayev on 22 December 2026.

**Result:** 6 of 11 criteria fully met, 4 partly met (Evidence of relevance, Requirements,
Prototype, Verification plan), 1 not met (Supervisor feedback).

## What the commission asked for the next pre-defense, and what we do

| # | Commission's request | Our decision | Task / evidence | Status |
|---|---|---|---|---|
| 1 | Collect an authentic corpus (≥ 500 messages, ≥ 150 scam) with consent and provenance; freeze the test set | Accept. Messages are collected with written consent and a source record, kept outside the public repository; the test set is frozen by a hash before any model is compared on it | [SAQ-19](https://saqbol.youtrack.cloud/issue/SAQ-19), [SAQ-50](https://saqbol.youtrack.cloud/issue/SAQ-50), [SAQ-22](https://saqbol.youtrack.cloud/issue/SAQ-22); protocol in [docs/09 §9.4](../09-verification-plan.md) | In progress: 29 real messages; course goal 150 (60 scams) by 17 January, 500 for the thesis |
| 2 | Check Kazakh speech recognition on devices; if it is missing, narrow the claim in the title and scope, or add Whisper/KSC2 | Accept the check. The app now asks the phone for a Kazakh recogniser (`kk_KZ`) and uses it; without one it says so and listens in Russian. We test it on a physical Android phone and an iPhone and record the result. If no phone offers Kazakh, we narrow the claim to "Kazakh and Russian SMS, Russian call speech" and keep Whisper/KSC2 as a thesis experiment | [SAQ-111](https://saqbol.youtrack.cloud/issue/SAQ-111), [SAQ-23](https://saqbol.youtrack.cloud/issue/SAQ-23), [SAQ-45](https://saqbol.youtrack.cloud/issue/SAQ-45) | Code done; device test pending |
| 3 | Run 3–5 structured interviews by the guide, including a bank or call-centre employee | Accept. Interviews follow the [guide](../02-relevance-evidence.md#23-interviews-with-potential-users); answers are recorded without names | [SAQ-3](https://saqbol.youtrack.cloud/issue/SAQ-3), [SAQ-49](https://saqbol.youtrack.cloud/issue/SAQ-49) | Planned by 8 January |
| 4 | Merge or close the open PRs, re-shoot screenshots from a tagged version, check SMS guard and call screening on a physical device | Accept. All open PRs were brought up to date and sent for review; screenshots are re-shot from the tag `pre-defense-2`; device checks use Danial's Android phone | [SAQ-114](https://saqbol.youtrack.cloud/issue/SAQ-114), [SAQ-45](https://saqbol.youtrack.cloud/issue/SAQ-45), [SAQ-46](https://saqbol.youtrack.cloud/issue/SAQ-46) | In progress |
| 5 | Balance the members' contributions: give A. Abdibay code tasks and a test device | Accept. Asylbek owns the dashboard and app defects BUG-08, 09, 10, 14, 15 and the device tests | [SAQ-115](https://saqbol.youtrack.cloud/issue/SAQ-115)–[SAQ-119](https://saqbol.youtrack.cloud/issue/SAQ-119) | Assigned, due 10 January |
| 6 | Obtain the supervisor's feedback and include it in the report | Accept. The written review of October and the December meeting are recorded | [docs/11](../11-supervisor-feedback.md), [SAQ-14](https://saqbol.youtrack.cloud/issue/SAQ-14) | Recorded |
