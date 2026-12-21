# ADR 0003. Disguised text is restored in the ML service

**Status:** accepted, December 2026. **Requirements:** FR-1, FR-3, NFR-2. **Task:** SAQ-100, BUG-01.

## Context
Testing showed that a scam SMS gets Safe (32%) instead of Scam (94%) when some Cyrillic letters are replaced by look-alike Latin ones.

## Options
| Option | Pros | Cons |
|---|---|---|
| A. Add disguised texts to the training data | No new code | Does not help the rules; new tricks need new training |
| B. Restore the text in the mobile app | Less work on the server | The web, API and calls are not protected; old versions stay |
| **C. Restore the text in the ML service** | One place for the model, rules, SMS and calls; works without training | The code must not damage brands and links |

## Decision
Option C. Latin letters and zeros are replaced only in words that also have Cyrillic letters and have no other Latin letters.
So `кapта` is restored, and `kaspi.kz` and `Kaspiге` are not changed. Invisible characters are removed, spaced letters are joined.

## Consequences
- The trigger words are returned in the spelling of the message, so the app can highlight them.
- About 1 ms for a text of 4,000 characters.
- A word written only with Latin letters is not restored.
- Results: [18-proof-of-concept.md](../18-proof-of-concept.md).
