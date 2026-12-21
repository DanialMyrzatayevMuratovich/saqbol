# SaqBol — runbook for Claude

Instructions for an assistant to clone this project and run the whole stack from scratch.
SaqBol detects fraudulent SMS and calls in Kazakh/Russian. It is ONE monorepo with four
apps: `saqbol-backend` (Go), `saqbol-ml` (Python), `saqbol-web` (Next.js), `saqbol-mobile`
(Flutter). Clients only talk to the backend; the backend calls the ML service over gRPC.

Agent tooling: skills and guard hooks in `.claude/`, checks with `python3 scripts/pipeline.py run checks`,
and messages from the other team member's agent with `python3 scripts/mailbox.py inbox`. See
[docs/agents.md](docs/agents.md).

## 1. Get the code

```bash
git clone https://github.com/DanialMyrzatayevMuratovich/saqbol.git
cd saqbol
```

There is only one repository — everything is inside it. No submodules.

## 2. Prerequisites

- **Docker Desktop must be running** (the one-command path uses it). Start it and wait until
  `docker info` succeeds.
- For local (non-Docker) development only: Go 1.25+, Python 3.10+, Node 20+, Flutter 3.41+.

## 3. Run everything (recommended: docker compose)

First create the env file with secrets — it is git-ignored and never committed:

```bash
cp .env.example .env
# For any exposed server, edit .env and set strong unique JWT secrets + POSTGRES_PASSWORD
# (openssl rand -hex 32). If ports 3000/8080/8000 are taken, override them in .env too.
```

Then start the stack. Use `docker compose` (v2 plugin); on older hosts the command is the
standalone `docker-compose`:

```bash
docker compose up -d --build      # or: docker-compose up -d --build
```

This builds and starts all five containers: postgres, redis, ml, backend, web.
Postgres/Redis are internal (no host ports). Published ports (override via `.env` if taken):

- Web dashboard: http://localhost:3000
- Backend API:   http://localhost:8080  (health: http://localhost:8080/health)
- ML REST:       http://localhost:8000/health   (gRPC is internal on 9090)

Wait for readiness, then smoke-test:

```bash
# wait for backend
until curl -sf http://localhost:8080/health >/dev/null; do sleep 2; done

# register a user + check a scam SMS end-to-end (client -> backend -> ml -> postgres)
B=http://localhost:8080/api/v1
TOKEN=$(curl -s -X POST $B/auth/register -H 'Content-Type: application/json' \
  -d '{"phone":"+77000000001","password":"secret123","name":"Demo"}' \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["access_token"])')
curl -s -X POST $B/sms/check -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"text":"Служба безопасности банка, назовите код из смс","source_number":"+77770001100"}'
```

A `verdict":"scam"` with `model_version":"baseline-tfidf-logreg-v1"` means the whole chain works.

Stop / reset:

```bash
docker compose down          # stop
docker compose down -v       # stop and wipe the database volume
```

### Admin panel access (web)
The admin pages (`/messages`, `/models`, metrics) require an admin user. In
`docker-compose.yml` set `ADMIN_PHONES` to the phone you registered, then:

```bash
docker compose up -d backend      # restart backend so it promotes that phone to admin
```

Log in on the web dashboard with that phone → admin pages work.

## ⚠️ Security — read before exposing this to the internet

- **Set unique JWT secrets** in `.env` (`JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`). The
  example values are placeholders — with known secrets anyone can forge admin tokens. The
  compose file now REQUIRES these to be set (it refuses to start otherwise).
- **HTTP is unencrypted.** Fine for a quick demo; for real data use TLS + a domain.
- **Keep the API private** if you don't need it public: set `BACKEND_BIND=127.0.0.1` in `.env`
  and reach it via an SSH tunnel — `ssh -L 8080:127.0.0.1:8080 user@server` — instead of
  binding to `0.0.0.0`.
- Rate limiting is on by default (`RATE_LIMIT_PER_MIN=60`).

## 4. Alternative deploy paths

- **Local Kubernetes (minikube):** see `k8s/README.md` → `./k8s/deploy.sh`.
- **Single VPS with k3s (IP, HTTP):** see `k3s/README.md` → `./k3s/deploy.sh`.

## 5. Run services individually (dev, optional)

```bash
# backend (needs postgres+redis; start them via `docker compose up -d postgres redis`)
cd saqbol-backend && cp .env.example .env && go run ./cmd/api

# ml
cd saqbol-ml && python3 -m venv .venv && source .venv/bin/activate \
  && pip install -r requirements.txt && bash scripts/gen_proto.sh \
  && python training/train_baseline.py && python -m app.server

# web
cd saqbol-web && npm install && echo 'NEXT_PUBLIC_API_BASE_URL=http://localhost:8080' > .env.local && npm run dev
```

Note: `saqbol-ml/app/generated/` (Python gRPC stubs) is git-ignored — regenerate with
`bash scripts/gen_proto.sh` (the Docker build does this automatically). The Go stubs
(`saqbol-backend/proto/ml/v1/*.pb.go`) ARE committed, so `go build` works out of the box.

## 6. Tests

```bash
cd saqbol-backend && go test ./...
cd saqbol-ml && source .venv/bin/activate && pip install -r requirements-dev.txt && python -m pytest -q
cd saqbol-mobile && flutter test
cd saqbol-web && npm test
```

The backend API integration tests (`saqbol-backend/internal/integration`) are skipped unless
`TEST_DATABASE_URL` and `TEST_REDIS_URL` are set. They wipe both stores, so use throwaway
containers. The tests refuse to start unless the database they actually connect to (after any
`?dbname=` / `?database=` override) has `test` as a separate word in its name, e.g. `saqbol_test`;
CI starts the same services itself:

```bash
docker run -d --name saqbol-test-pg -e POSTGRES_USER=saqbol -e POSTGRES_PASSWORD=saqbol \
  -e POSTGRES_DB=saqbol_test -p 127.0.0.1:55432:5432 postgres:16-alpine
docker run -d --name saqbol-test-redis -p 127.0.0.1:56379:6379 redis:7-alpine
cd saqbol-backend && TEST_DATABASE_URL='postgres://saqbol:saqbol@127.0.0.1:55432/saqbol_test?sslmode=disable' \
  TEST_REDIS_URL='redis://127.0.0.1:56379/0' go test ./internal/integration/
```

## 7. Android app build — DO THIS ONLY WHEN THE USER EXPLICITLY ASKS

Do NOT build or open the Android app automatically. Only when the user explicitly commands it:

`API_BASE_URL` is REQUIRED — the app's built-in default is `http://localhost:8080`, which on a
phone points at the phone itself, not your backend. Always pass `--dart-define`:

```bash
cd saqbol-mobile
flutter pub get

# Android EMULATOR + backend on the SAME machine: 10.0.2.2 is the emulator's alias for the host
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Real phone on the same Wi-Fi: use the host's LAN IP (e.g. 192.168.x.x)
# Remote server: use its public IP/domain
flutter build apk --dart-define=API_BASE_URL=http://<SERVER_IP_OR_LAN_IP>:8080
```

Android cleartext HTTP is already enabled (`usesCleartextTraffic="true"`). **iOS is NOT** — to
run over plain `http://` on iOS you must add an ATS exception (`NSAppTransportSecurity` →
`NSAllowsArbitraryLoads = true`) to `saqbol-mobile/ios/Runner/Info.plist` (a security
trade-off; do it only for an HTTP demo).

To open in Android Studio: open the `saqbol-mobile/` folder, let Gradle sync, pick a device,
and set the same `--dart-define=API_BASE_URL` in the run configuration.

## 8. Team workflow — read before changing anything

Two students work in this repository, each from their own GitHub account. Follow
[CONTRIBUTING.md](CONTRIBUTING.md). In short:

- Every change belongs to a YouTrack task `SAQ-<id>` (https://saqbol.youtrack.cloud/issues/SAQ).
  If the user has not named one, ask which task the work is for.
- Branch from an up-to-date `main` as `SAQ-<id>-<slug>`; commit messages start with `SAQ-<id>: `.
- Never commit or push to `main` (it is protected) and never force-push. Open a PR and request a
  review from the other team member.
- Merge only when the user asks, and only after the other member's approval:
  `gh pr merge <n> --merge --delete-branch --match-head-commit <full sha>`. Never bypass or change
  branch protection. Do not merge a stacked PR (base is a feature branch) before its own approval:
  outside `main` GitHub does not enforce it, and `gh pr merge --auto` merges such a PR at once.
- Before committing, check that `git config user.name` / `user.email` belong to the person you are
  working for.
- Never commit secrets (`.env`, tokens) or personal data (real SMS with names or numbers, interview
  notes with names).
- Project documentation lives in `docs/` (English); diagrams are PlantUML in `diagrams/src/`
  with exports in `diagrams/export/`.
