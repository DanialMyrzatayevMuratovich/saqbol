# 9. Verification and Evaluation Plan

## 9.1 What we must demonstrate

The project aim ([proposal](01-project-proposal.md#13-aim)) is reached when we can show four things:

| Claim | Evidence | Section |
|---|---|---|
| The system works as specified | Every *Must* requirement passes its acceptance criterion | 9.2, 9.8 |
| It detects authentic received scam messages well | Recall (scam) ≥ 0.90 at FPR ≤ 0.10 on the **planned authentic held-out test set**, and better than the baseline evaluated on the same split | 9.3, 9.4 |
| It warns in time | SMS p95 < 1 s; call alert < 3 s after the trigger phrase is recognised | 9.5, 9.6 |
| Users understand and accept it | Usability test: task success, SUS ≥ 68, and the explanation is understood | 9.7 |

## 9.2 Test levels

| Level | What | Tools | Exists today | To add |
|---|---|---|---|---|
| Unit | Token issuing / validation, mock classifier (Go); rule engine and pipeline thresholds (Python); highlighted triggers and locale behavior (Flutter); verdict labels (web) | `go test`, `pytest`, `flutter test`, `vitest` | Test sources exist in all four components; record executed counts and results against the submitted commit, rather than combining counts from pending branches | Store layer, reputation updates, batch check |
| API integration | Every `/api/v1` endpoint: status codes, validation, auth (401), admin role (403), ownership (404 on another user's message) | Go `httptest` + mock classifier + PostgreSQL and Redis (services in CI) | Tests in `saqbol-backend/internal/integration` (SAQ-34, SAQ-26); the CI backend job runs them against a dedicated test database and refuses any other database | — |
| End-to-end | Fresh clone → `docker compose up` → register → SMS check → verdict `scam` with `model_version` | Smoke script from `CLAUDE.md` | Manual | Run in CI on pull requests |
| ML evaluation | Protocol in 9.4 | `training/evaluate.py`, Colab notebook | Partial (9.3) | SAQ-22 |
| Real-time call | Protocol in 9.5 | Scripted calls, device logs | Server part on 5 scripted calls (9.6.1) | Speech on real phones: SAQ-23, SAQ-51 |
| Performance | Protocol in 9.6 | `saqbol-backend/cmd/latency`; backend Prometheus metrics | First local run (9.6.1) | Run on the demo server (SAQ-29) |
| Device | Android: SMS permission, inbox scan, incoming SMS notification, call screening on at least 2 devices (Android 10+); iOS: manual check; live-call path subject to per-locale capability tests | Physical devices | No versioned physical-device result is recorded here; Asylbek has no suitable Android phone available as of 22 October | Borrowed devices and a checklist per release, including unavailable-locale behaviour |
| Usability | Protocol in 9.7 | SUS questionnaire, observation notes | None yet | SAQ-30 |
| Security | Secrets not in Git, JWT secrets required, rate limit, admin role, input limits | Code review, `gitleaks`, manual API checks | Partly | Before each pre-defense |

CI builds, lints and runs the unit tests of all four apps on every push and pull request since
PR #17 (SAQ-33). Before it, at `main` `91862dc`, CI only built and linted the components.

## 9.3 Current baseline

The baseline approach is `baseline-tfidf-logreg-v1`: TF-IDF word 1–2-grams and Logistic Regression
with balanced class weights, combined with the rule engine. Its model-version name alone does
not identify a particular training corpus or saved model artifact.

**Version boundary.** The reviewed main checkout `91862dc` contains **2,248** training rows:
2,020 template-generated Kazakh/Russian examples, 184 unique examples from the
`Yerassyl04/Spam-kazakh` student course project, and 44 Russian seeds written by the team.
The latter two sources form the **228 course/seed examples selected by source metadata**
([dataset card §12.4](12-dataset-card.md#124-what-real-means-in-the-scripts)), of which 47 are labelled `scam`.
The experiment code calls this source-filtered cohort "non-template"; that label establishes
neither human authorship of the 184 imported examples nor receipt as an SMS. None of the 228 has
established provenance as an SMS somebody actually received. They are not the authentic test
set proposed in §9.4.

The table below was **re-measured on 15 December 2026** with `training/evaluate_real.py` at
commit `3f1550af5e6bb127d1970fbcb7f594a122fa97b8` (PR #14), on the expanded **4,457-row** corpus:
the 2,248 originals plus 2,209 deduplicated English translations (`saqbol-ml/data/train.csv`,
sha256 `b8b161d81341dede3c1497318e011fd8ac42ac128925b1b5c23a40541fc0b85e`). These are exploratory
diagnostics. They must not be attributed to the 2,248-row checkout `91862dc` or presented as
real-world performance.

| Protocol | n | Precision | Recall (scam) | F1 | FPR | ROC-AUC |
|---|---|---|---|---|---|---|
| A. 5-fold CV grouped by connected original/translation/template family; all expanded-corpus rows; model only, threshold 0.5 | 4,457 | 0.926 | 0.957 (0.95–0.97) | 0.941 | 0.061 | 0.975 |
| B. Same predictions as A, scored only on the non-template examples | 228 | 1.000 | 0.468 (0.32–0.62) | 0.638 | 0.000 | 0.949 |
| C1. Train on synthetic rows outside the test examples' families; test on all non-template examples; model only, threshold 0.5 | 228 | 0.677 | 0.447 (0.30–0.60) | 0.538 | 0.055 | 0.821 |
| C2. As C1; configured threshold 0.8; model only | 228 | 1.000 | 0.021 (0.00–0.06) | 0.042 | 0.000 | 0.821 |
| C3. As C1; combined pipeline: max(model, rules), threshold 0.8 | 228 | 1.000 | **0.511 (0.36–0.66)** | **0.676** | 0.000 | 0.876 |

The intervals are 95% bootstrap intervals for scam recall: 2,000 resamples, seed 42, using the
labelled scam rows of each cohort (47 for B and C1–C3). The binary task is `scam` versus the rest;
`suspicious` and `safe` are both in the negative class.

**What changed since the 22 October table.** The author-reported table in
[PR #25 at `37305a2`](https://github.com/DanialMyrzatayevMuratovich/saqbol/blob/37305a21be70045ef60fb8e6d8077b6aea99690b/docs/09-verification-plan.md#93-current-baseline)
kept only the first original of an English sentence that several originals translate to. The
other links were lost before grouping, and in the PR #14 review 28 original/translation pairs
crossed GroupKFold folds. `merge_datasets.py` now writes a `family` id computed from every
original → English mapping before deduplication, and the trainers group by template,
`translated_from` and `family` (1,184 groups instead of 1,214). Regrouping changed A (precision
0.935 → 0.926, F1 0.946 → 0.941, FPR 0.053 → 0.061, ROC-AUC 0.976 → 0.975) and B's ROC-AUC
(0.942 → 0.949). C1–C3 did not change: their 4,001 training rows already excluded every test
family. The Colab notebook is pinned to the same commit and hash; XLM-R has not been run on this
data, so no XLM-R result is reported.

**Reproduction and isolation.** Run `python training/evaluate_real.py` from `saqbol-ml/` at the
commit above (measured with Python 3.10, scikit-learn 1.5.2 and NumPy 1.26.4). `tests/test_grouping.py`
checks that all 2,248 mappings in `translations_en.csv`, duplicate English strings included,
share a fold, that none crosses the C1–C3 split, and that `train.csv` equals the merge of its
sources. The variable name `real` or source-prefix test identifies the non-template cohort; it
does not authenticate received SMS. These safeguards cover exact templates and recorded
translation links; they are not a claim that all semantic duplicates are detected. To accept a
reproduced result, record the exact commit, input-data hash, model/rule configuration, split
membership, overlap checks, environment, command and output.

**Reading the table**

- In the reported experiments, the template-heavy full corpus scores much higher than the
  non-template diagnostic (A versus B). C1–C3 use a different training protocol. This motivates
  testing on authentic data; it does not quantify the gap to real-world use.
- At threshold 0.8 the model alone rarely marks these course/seed examples as scam (C2); the
  combined model/rules diagnostic performs differently (C3). Neither establishes field quality.
- Only 47 examples are labelled scam, so the diagnostic is small and its intervals are wide.
  Collecting authentic messages with documented provenance (SAQ-19) remains a priority.

**C3 is an exploratory diagnostic reference**, not the final real-world baseline score. For the
success comparison, rerun the baseline and each candidate on the same new held-out authentic
test set under §9.4; never compare a new model's authentic-data score to C3's different cohort.

## 9.4 ML experiment protocol

**Data split**

1. Collect **at least 500 authentic received messages in total, including at least 150 labelled
   scams** (SAQ-19). Record collection permission, source/provenance and anonymisation, and label
   them using the agreed guideline (SAQ-20). A second member independently re-labels at least
   20% (at least 100 at the minimum collection size); report Cohen's κ and resolve disagreements.
   The existing 228 course/seed examples do not count toward this collection target.
   *Course target (PA2, 20 December 2026):* 150 new authentic messages, at least 60 of them scams, by 17 January 2027.
   The 500/150 target is for the diploma. The 29 messages of the first check (14 December 2026, `docs/18`) are not used in the held-out test set.
2. Freeze an **authentic held-out test set of about 30% of the collected messages**, stratified by
   label, language and category where counts permit. At the minimum collection size this is
   about 150 total test messages, not a promise of 150 test scams. Freeze it before model/rule
   tuning; never use its examples or translations for training or threshold selection.
3. Use the remaining authentic messages plus allowed templates/translations for training.
   Explicitly link each translation to its original and keep connected template/near-duplicate
   families in one partition. Validate and export split membership and overlap checks. Main's
   current text-normalisation grouping alone does not establish source/translation isolation;
   the newer implementation referenced in §9.3 still needs verification for each dataset.
4. Select thresholds on a validation split from the training side, not on the held-out test set.
   Preserve the split, dataset hash and configurations so baseline and candidate runs are comparable.

**Models compared**

| Model | Role |
|---|---|
| TF-IDF + LR (+ rules) | Baseline approach from C3, rerun on the new shared authentic-data split |
| TF-IDF + LinearSVM, TF-IDF + Naive Bayes | Classical alternatives |
| XLM-RoBERTa-base, fine-tuned (Colab T4) | Main candidate |
| XLM-R + rules | Deployed configuration candidate |

**Metrics.** Recall (scam) is primary. We also report precision, F1, FPR, ROC-AUC and PR-AUC, each
with 95% bootstrap confidence intervals, plus a confusion matrix per scam category.

**Slices.** Results are broken down by:
- language: Kazakh, Russian, code-switched;
- category: fake bank, fake police, Kaspi, prize, phishing;
- hard negatives: genuine bank, OTP and delivery messages that contain scam keywords.

**Robustness.** We re-score the test set after automatic perturbations:
- Latin ↔ Cyrillic look-alike letters;
- inserted spaces or dots in keywords;
- obfuscated links such as `kaspi-kz[.]com`;
- removed Kazakh-specific letters (қ→к, ү→у…).

**Success criterion (NFR-2).** The selected model reaches recall ≥ 0.90 at FPR ≤ 0.10 on the planned
authentic held-out test set, and its recall CI lies above the baseline's on that same split.
This criterion is not met by any claim about the 228-example diagnostic. If no model reaches
0.90, we report the best achieved point and the precision–recall trade-off honestly.

## 9.5 Real-time call evaluation

**Status and test boundary.** These are planned evaluations. The reviewed main mobile code at
`91862dc` requests Russian (`ru_RU`); Kazakh speech recognition has not been demonstrated. Since
SAQ-111 (PR #50) the app requests `kk_KZ` when the phone offers it and shows the requested locale
on the call screen, which this test records.
Classifying typed or prepared Kazakh transcripts can test the inference path without ASR, but
cannot demonstrate Kazakh audio recognition, capture of a telephone conversation, or end-to-end
call detection. Keep transcript-only and audio-to-alert results in separate reports.

**Capability check before audio testing.** For each device, record OS, recogniser/provider,
available locale IDs and network/offline mode. Verify that the requested Kazakh or Russian locale
is actually supported and selected; an app-interface language switch is not proof. If no supported
locale exists or recognition cannot start, record **unavailable** and require a visible failure
message or an explicitly selected, labelled fallback (for example, manual transcript input).
Do not silently switch Kazakh speech to Russian or count a transcript fallback as a successful
audio test. Report unavailable devices/scenarios separately so supported-subset scores do not
imply full coverage. Device APIs may use remote recognition services; record the processing
destination and consent rather than assuming audio stays on the device.

**Material.** 20 scam scripts and 20 benign scripts, 10 + 10 in each language. Scam scripts follow
the documented local schemes (fake bank, eGov → "Стоп-кредит", fake operator, police). Benign
scripts include real-sounding bank and delivery calls that use the same keywords. Each script marks
the **trigger utterance**, the first sentence after which a careful listener should be alarmed.

**Procedure.** First inject prepared transcripts to check classification and the alert interface.
For devices/locales that pass the capability check, two team members then read each script as a
staged phone call on speakerphone, with the SaqBol app listening on a second phone. Record actual
utterances for the reference transcript and log timestamps for speech, recognised fragments,
server responses and the alert. The second-phone arrangement is a controlled prototype condition,
not proof of direct access to live-call audio on one phone.

**Measures**

| Measure | Definition | Target |
|---|---|---|
| STT word error rate | Against the reference transcript of what was actually spoken, per supported device/locale; report capability failures separately | Report; investigate fallback if WER > 30% |
| Detection rate | Share of scam scenarios that raise an alert; report transcript-only and audio-to-alert paths separately with denominators and unavailable cases | ≥ 0.90 target for the intended audio path |
| False alarm rate | Share of benign scenarios that raise an alert, separately for each test path | ≤ 0.10 |
| Time to alert | From the end of the trigger utterance being recognised to the alert on screen | p95 < 3 s (NFR-1) |
| Speech-to-alert delay | From the spoken trigger ending to the alert; includes recognition and network delays | Report separately from the post-recognition target |
| Early detection | Share of the call elapsed when the alert fires | Report (compare with Cho & Seo, 2025) |

**Conditions.** Quiet room, phones 30 cm apart, Wi-Fi to the demo server. We also run one noisy
repetition. Device models, OS versions and the network are recorded with the results.

## 9.6 Performance

- **SMS check latency:** 100 sequential and 100 concurrent (10 workers) requests to
  `/api/v1/sms/check` with a fixed set of messages on the demo server. Report p50, p95 and p99 from
  the client side, plus backend and ML timings (`detections.latency_ms`, Prometheus).
  Target: p95 < 1 s.
- **Inbox scan:** time to check 100 messages through `/sms/check/batch`.
- **Conditions:** the deployment configuration (Docker Compose or k3s), CPU and RAM of the server,
  model version and network are recorded for every run.

### 9.6.1 First measurement (2026-10-22, SAQ-24)

Tool: `saqbol-backend/cmd/latency` (`go run ./cmd/latency -api <url> -n 100 -workers 10`), which
prints the tables below.

**Conditions.**
- **Machine:** Apple M4 laptop, 10 cores, 16 GB RAM, macOS 26.6.
- **Stack:** Docker Desktop 29.1.3 (VM: 10 CPUs, 11.7 GB). `docker compose` stack built from
  `main` at `91862dc`, with the real ML service (`baseline-tfidf-logreg-v1`, `ML_MOCK=false`).
- **Client:** the client runs on the same machine, so there is no network latency.
- **Rate limiting:** turned off for the run (`RATE_LIMIT_PER_MIN=0` in a local override), otherwise
  the limiter answers 429 after 60 requests.
- **Warm-up:** 5 warm-up requests are not counted.

**SMS check, client side (`POST /api/v1/sms/check`)**

| Run | Requests | Errors | p50 | p95 | p99 | max |
|---|---|---|---|---|---|---|
| Sequential | 100 | 0 | 2.1 ms | 3.0 ms | 3.8 ms | 38.4 ms |
| Parallel, 10 workers | 100 | 0 | 12.0 ms | 15.4 ms | 16.7 ms | 17.6 ms |

Parallel throughput: 100 requests in 124 ms, about 800 requests/s. The model's own time, as stored
in `detections.latency_ms` over all 505 checks of the run, is 0.7 ms on average, with p95 of 1 ms
and a maximum of 36 ms (the first call).

**Inbox scan (`POST /api/v1/sms/check/batch`, 100 messages):** 142, 134 and 132 ms in three runs.

> **Caveat.** These three batch timings were recorded with the first version of the tool, which
> accepted a batch when the answer was HTTP 200 with 100 entries and did not check each entry.
> The backend reports per-message failures inside an HTTP 200 answer, so these runs are not
> verified as complete scans. The tool now checks every entry's error and verdict, reports failed
> messages and failed runs separately, and times only complete scans; the batch measurement must
> be repeated with it before these numbers are used.

**Call alert, server part (`/ws/call`).** Five scripted calls were sent phrase by phrase, as speech
recognition would deliver them. Each time is from sending a phrase to the server's answer.

| Script | Trigger phrase | Alert at phrase | Answer time at alert | Result |
|---|---|---|---|---|
| RU fake bank | 4 | 4 | 1.8 ms | correct |
| RU fake police | 3 | 3 | 1.7 ms | correct |
| KK fake bank | 3 | 3 | 1.7 ms | correct |
| RU courier (benign) | — | no alert | — | correct |
| RU bank reminder (benign) | — | no alert | — | correct |

**Reading.**
- The server and model are far below the NFR-1 targets (SMS p95 < 1 s, call alert < 3 s).
  These are lower bounds. The demo server adds network time, and a call adds the OS/platform
  speech recognition and rendering on the phone (SAQ-86: the client uses the platform recogniser;
  local-only audio processing is not enforced).
- Still to measure:
  - the same tool against the demo server once it has TLS (SAQ-29);
  - the full time-to-alert with speech on real phones (§9.5, SAQ-23, SAQ-51).
- The five call scripts only show that the alert logic works end to end. They are not a
  detection-rate estimate.

## 9.7 Usability evaluation

- **Participants:** ≥ 5, including at least 2 people aged 55+ and 1 relative who would set it up
  for someone else (matches the interview profiles in [relevance evidence](02-relevance-evidence.md)).
- **Tasks:** (1) check a suspicious SMS; (2) explain in their own words why it is dangerous and
  what to do; (3) turn on automatic protection; (4) run live analysis during a staged call;
  (5) mark a false alarm.
- **Measures:** task success without help, time on task, errors, SUS questionnaire (target ≥ 68),
  and comprehension of the explanation in task 2.
- **Explanation check (assumption A4):** half of the participants first see a verdict card without
  trigger phrases or advice, the other half with them. We compare the answers to task 2.

## 9.8 Acceptance

A requirement is accepted when its criterion in the [requirements draft](https://github.com/DanialMyrzatayevMuratovich/saqbol/blob/46a3364f95f81ab53cd0bc5b658a921ec53547db/docs/06-requirements.md)
(PR #8, pending review/merge) is met by the
listed verification method. Results are recorded per pre-defense in
`docs/results/` (test report, ML metrics, latency and usability results) and linked from the
YouTrack task that closes the requirement.

## 9.9 Schedule

| When | What |
|---|---|
| Pre-defense 1 (24 Oct 2026) | Plan; versioned, author-reported exploratory baseline (9.3); explicit data and Kazakh ASR limitations |
| Pre-defense 2 | Authentic test set frozen; XLM-R vs baseline on that split; API integration tests in CI; first latency measurements |
| Final pre-defense | Call evaluation (9.5), performance (9.6), usability study (9.7), full results |
