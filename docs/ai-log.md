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
| 22 December 2026 | Claude Code | SAQ-108: link kinds and look-alike domains, rules for new schemes, 489 synthetic training rows with English renderings, regression tests | Branch `SAQ-108-real-scam-patterns` |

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
6. *SAQ-108.* "Fix BUG-03, BUG-16 and BUG-17 in the ML service. Honest, reproducible metrics matter more
   than pretty numbers." AI wrote the 489 synthetic rows of `synthetic_patterns.csv`; no real message
   was read or copied for them (`docs/12-dataset-card.md` §12.8).

Asylbek Abdibay keeps the entries about his own use of AI.
