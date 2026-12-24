# AI Log

AI tools used in the project, their purpose and the key prompts. The team is responsible for the result.

| Period | Tool | Purpose | Result |
|---|---|---|---|
| July 2026 | Claude Code (Anthropic) | Parts of the prototype code | 7 commits with the author `Claude` in `main` |
| October 2026 | Claude Code | Search for sources, drafts of the analysis and design documents | `docs/01`–`docs/11` |
| October 2026 | Claude Code | Code, tests and fixes in pull requests | Parts of PR #14–#28 |
| 13 December 2026 | Claude Code | Test cases and their run on a local copy of `main` | 49 test cases, 15 defects |
| 14 December 2026 | Claude Code | PA1: check of requirements and links, text of the report, course charter, this log | PA1 report, `docs/13-course-charter.md` |
| 15 December 2026 | Claude Code | GitHub and YouTrack on Danial's instruction: fixes for Asylbek's review remarks, reviews of Asylbek's PRs, merges of approved PRs, Redis timeout in the rate limiter, new tasks | Fixes in PR #14, #18, #21, #23, #25, #28; reviews of #34, #37, #38; merges of #39, #34, #38; PR #41; SAQ-101…104 |
| 24 December 2026 | Claude Code | Design v2 in the mobile app on Danial's instruction: colour tokens, Nunito, shared components, all 11 screens, Kazakh and English texts, widget tests, screenshots, a check on the Android emulator | SAQ-145, branch `SAQ-145-mobile-redesign-v2`, `screen/app-v2/` |

The exact prompts of July and October 2026 were not saved, so they are not reconstructed here.

## Key prompts, December 2026

The prompts were written in Russian. The translation is shortened.

1. *Testing.* "Let us take SaqBol for the test plan, smoke and regression suites. Save all the defects,
   we will fix them later, this is our diploma project."
2. *PA1, check.* "Study the PA1 assignment. It seems that everything is already done, our project is SaqBol."
   The answer listed the gaps: a third user conversation, the report, MVP and success criteria, the AI log.
3. *PA1, form of submission.* "Asylbek is in another group, so only my part."
4. *PA1, user evidence.* Notes of the conversation with older women, written by Danial, with the request to add
   them. AI translated and shortened the notes (I3 in `docs/02`). AI did not invent any answers.
5. *GitHub, 15 December.* "Take full control of GitHub. You do the merging too. Do everything that is
   needed, merge all PRs, open PRs, give Asylbek his tasks." Merges into `main` still waited for
   Asylbek's approval. One mistake: PR #25 was merged into its feature-branch base before his
   re-review; its changes reach `main` only through PR #14, which he reviews.

6. *Design v2, 24 December.* "Apply the new SaqBol design (palette A, version 2, iPhone mockups)
   to `saqbol-mobile`. Do not touch the logic, the API or the backend; only the look and the texts
   listed." After the plan: "Do everything, in my name. If it was Asylbek's task, move it to me."
   AI wrote the code, the tests and the new Kazakh texts. Each new Kazakh text is marked in
   `strings.dart` for a native speaker's check.

Asylbek Abdibay keeps the entries about his own use of AI.
