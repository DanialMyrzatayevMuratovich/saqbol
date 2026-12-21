# SaqBol — scam SMS and call detection for Kazakh and Russian

**SaqBol** (*сақ бол*, Kazakh for "stay alert") checks SMS and phone-call speech for fraud in
**Kazakh and Russian**. It gives a verdict (safe / suspicious / scam), the scheme (fake bank, fake
delivery, relative in trouble…), the words that triggered it, and advice on what to do.

Diploma project, Software Engineering, Astana IT University · Team: Danial Myrzatayev,
Asylbek Abdibay · Supervisor: Zhibek Nurzhanovna Sarsenova

| Check an SMS | Kazakh SMS | Live call alert | Admin dashboard |
|---|---|---|---|
| <img src="screen/app-dark/07-check-sms-ru-result.png" width="200"> | <img src="screen/app-dark/09-check-sms-kk-result.png" width="200"> | <img src="screen/app-dark/11-call-alert.png" width="200"> | <img src="screen/web/02-dashboard.png" width="320"> |

All screenshots: [`screen/`](screen/README.md).

## What it does

| Feature | Where | State |
|---|---|---|
| Check a pasted or shared SMS: verdict, probability, scheme, highlighted trigger words, advice | App, API | ✅ works |
| Kazakh, Russian and mixed text; Latin look-alike letters restored before the check (`Kаspi` with a Latin `a`) | ML service | ✅ works |
| Rules for real schemes: fake bank or delivery, relative in trouble, investments, `.apk` files, look-alike domains | ML service | ✅ works |
| Sender-number reputation from users' checks and feedback (each user counts once) | API | ✅ works |
| Android: scan the SMS inbox and check incoming SMS automatically | App | ✅ emulator; physical phone pending |
| Android: warning on an incoming call from a risky number (call screening) | App | ✅ emulator; physical phone pending |
| Live call analysis on speakerphone: speech → text by the phone's recogniser → risk of the last 2,000 characters after every phrase → alert with vibration | App, API | ✅ code and tests; Kazakh when the phone offers a Kazakh recogniser, otherwise Russian with a note on screen. Physical-phone check pending |
| Feedback on a verdict, history of checks | App, API | ✅ works |
| Delete a checked message or the whole account; the server keeps a record of consent; data older than 12 months is deleted | App, API | ✅ works (NFR-12, NFR-13) |
| Interface in Kazakh, Russian and English | App | ✅ works |
| Admin dashboard: statistics, flagged messages (phones masked), model versions | Web | ✅ works |
| iPhone | App | 🟡 builds for the iOS simulator in CI (first green run on 22 December 2026, PR #51); SMS check by pasting, history, live call analysis through Apple speech recognition; a run on a physical iPhone is pending. No SMS inbox or call screening: iOS gives apps no access to SMS or incoming calls |

## How it works

![Components](diagrams/export/component.svg)

The app and the dashboard call only the Go backend. The backend stores data in PostgreSQL, limits
requests with Redis and calls the Python ML service over gRPC. The ML service restores disguised
letters, runs a rule engine and a TF-IDF + logistic-regression model, and returns the higher
probability with the reasons. During a call the phone's own speech recogniser turns speech into
text; SaqBol sends and stores text only, never audio.

| Part | Stack |
|---|---|
| [`saqbol-backend`](saqbol-backend) | Go 1.25, Gin, pgx, Redis, gRPC, JWT |
| [`saqbol-ml`](saqbol-ml) | Python, scikit-learn, FastAPI, gRPC |
| [`saqbol-mobile`](saqbol-mobile) | Flutter (Android, iOS), Riverpod, Dio, Kotlin for Android call screening |
| [`saqbol-web`](saqbol-web) | Next.js, TypeScript, Tailwind, Recharts |
| Ops | Docker Compose, k3s / Kubernetes, GitHub Actions |

Why these choices: [technology comparison](docs/05-technology-comparison.md) and
[architecture decisions](docs/adr/README.md). API: [docs/api.md](docs/api.md).

## Run it

Requirements: Docker Desktop running (`docker info` works).

```bash
git clone https://github.com/DanialMyrzatayevMuratovich/saqbol.git
cd saqbol
cp .env.example .env              # set JWT_ACCESS_SECRET, JWT_REFRESH_SECRET, POSTGRES_PASSWORD
docker compose up -d --build      # postgres, redis, ml, backend, web (first build ~5 min)
```

| Service | Address |
|---|---|
| Web dashboard | http://localhost:3000 |
| Backend API | http://localhost:8080 (`/health`) |
| ML service (debug) | http://localhost:8000/health |

Check the whole chain (register → check a scam SMS):

```bash
until curl -sf http://localhost:8080/health >/dev/null; do sleep 2; done
B=http://localhost:8080/api/v1
TOKEN=$(curl -s -X POST $B/auth/register -H 'Content-Type: application/json' \
  -d '{"phone":"+77000000001","password":"secret123","name":"Demo"}' \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["access_token"])')
curl -s -X POST $B/sms/check -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"text":"Служба безопасности банка, назовите код из смс","source_number":"+77770001100"}'
```

Expected: `"verdict":"scam"`. For the admin pages put the registered phone into `ADMIN_PHONES` in
`.env` and run `docker compose up -d backend`. Stop: `docker compose down` (`-v` also wipes the data).

**Mobile app** ([details](saqbol-mobile/README.md)):

```bash
cd saqbol-mobile && flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080        # Android emulator
flutter run --dart-define=API_BASE_URL=http://localhost:8080       # iOS simulator
flutter build apk --release --dart-define=API_BASE_URL=http://<server-or-LAN-IP>:8080
```

Other deployments: [k3s on one VPS](k3s/README.md), [minikube](k8s/README.md).
Before exposing the API to the internet read the security notes in [CLAUDE.md](CLAUDE.md)
(unique JWT secrets, TLS, `/metrics` closed on the proxy).

## Tests

| Part | Command |
|---|---|
| Backend unit tests | `cd saqbol-backend && go test ./...` |
| Backend API integration tests (PostgreSQL + Redis) | set `TEST_DATABASE_URL` and `TEST_REDIS_URL`, see [CLAUDE.md](CLAUDE.md) and `saqbol-backend/internal/integration` |
| ML service | `cd saqbol-ml && python -m pytest -q` |
| Mobile app | `cd saqbol-mobile && flutter analyze && flutter test` |
| Android call-screening logic (Kotlin) | `cd saqbol-mobile/android && ./gradlew :app:testDebugUnitTest` |
| Web dashboard | `cd saqbol-web && npm run lint && npm test && npm run build` |

[GitHub Actions](https://github.com/DanialMyrzatayevMuratovich/saqbol/actions) runs the backend
(with the integration tests), ML, mobile and web checks on every pull request, and an iOS-simulator
build for changes in the app. Test
plan, cases and results: [verification plan](docs/09-verification-plan.md),
[acceptance tests](docs/14-acceptance-and-backlog.md).

## Known limitations

We state these openly; each has a task.

- **Model quality on real SMS is not proven yet.** Most training data are templates. A frozen test
  set of real, consented SMS (goal: 500 messages, 150 scams) is being collected ([SAQ-50](https://saqbol.youtrack.cloud/issue/SAQ-50)).
- **Kazakh speech depends on the phone.** SaqBol uses the phone's recogniser. If the phone has no
  Kazakh recogniser, the app says so and listens in Russian ([SAQ-111](https://saqbol.youtrack.cloud/issue/SAQ-111)).
  Whisper/KSC2 is an experiment for the thesis, not part of the app.
- **Not yet checked on a physical phone:** incoming-SMS check, call screening and live call analysis
  were tested on the Android emulator only ([SAQ-45](https://saqbol.youtrack.cloud/issue/SAQ-45)).
- **iPhone:** iOS gives apps no access to SMS and no call screening; on iPhone SaqBol checks pasted
  messages and listens on speakerphone. Whether iOS lets an app hear a cellular call on speaker is
  not tested yet (also not on Android): the device test decides it.
- **Demo deployment uses HTTP.** TLS is planned for the public server (NFR-3).

Full record of what is and is not proven: [implementation and evidence status](docs/implementation-evidence.md).

## Documentation

| Topic | Document |
|---|---|
| Problem, users, scope | [Proposal](docs/01-project-proposal.md), [relevance evidence](docs/02-relevance-evidence.md) |
| Related work | [Literature review](docs/03-literature-review.md), [existing systems](docs/04-existing-systems-comparison.md), [technologies](docs/05-technology-comparison.md) |
| Requirements | [FR and NFR](docs/06-requirements.md), [acceptance tests and backlog](docs/14-acceptance-and-backlog.md), [standards](docs/15-standards-check.md) |
| Design | [Architecture](docs/07-architecture.md), [ADRs](docs/adr/README.md), [diagrams](diagrams/README.md), [API](docs/api.md) |
| Data and ML | [Dataset card](docs/12-dataset-card.md), [proof of concept](docs/18-proof-of-concept.md) |
| Verification | [Verification plan](docs/09-verification-plan.md), [prototype](docs/08-prototype.md) |
| Project management | [Plan](docs/16-project-plan.md), [risks](docs/17-risk-register.md), [progress (MTR)](docs/20-mtr-progress.md) |
| Reviews | [Supervisor feedback](docs/11-supervisor-feedback.md), [PA2 review](docs/19-pa2-review.md), [team reviews](docs/reviews/README.md) |
| All documents | [docs/](docs/README.md) |

## Team and process

| Member | Responsibilities |
|---|---|
| **Danial Myrzatayev** (SE-2412) | Team lead; backend (Go); ML service and experiments; infrastructure and CI; architecture and documentation |
| **Asylbek Abdibay** (SE-2427) | Mobile app and web dashboard features; user research and usability testing; real-data collection; device testing; code review |

Every change starts as a task in [YouTrack](https://saqbol.youtrack.cloud/agiles/204-1/current)
(guest read access), goes into a branch `SAQ-<id>-<slug>` with commits `SAQ-<id>: …`, and reaches
the protected `main` only through a pull request approved by the other member. Rules:
[CONTRIBUTING.md](CONTRIBUTING.md).

Both members use AI coding assistants; what was used, when and for what is logged in
[docs/ai-log.md](docs/ai-log.md). Shared agent tooling: [docs/agents.md](docs/agents.md).

## License

The code and the team's own documents and data are released under the [MIT License](LICENSE),
© 2026 Danial Myrzatayev and Asylbek Abdibay. Third-party data in `saqbol-ml/data` keeps the terms
of its source: the Kazakh rows from [Yerassyl04/Spam-kazakh](https://github.com/Yerassyl04/Spam-kazakh)
have no licence, so their author keeps all rights (see the [dataset card](docs/12-dataset-card.md)).
Dependencies and their licences: [docs/licenses.md](docs/licenses.md).
