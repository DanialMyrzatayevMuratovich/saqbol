# API reference

The backend (`saqbol-backend`, Go + Gin) is the only service that clients call. It serves REST under
`/api/v1`, a WebSocket for live calls, and health/metrics endpoints. The ML service is internal and
is reached only by the backend over gRPC (`saqbol-backend/proto/ml/v1`).

Base URL in the local stack: `http://localhost:8080`. All bodies are JSON (`Content-Type: application/json`).

## Conventions

| Topic | Rule |
|---|---|
| Authentication | `Authorization: Bearer <access_token>` on every route except `/auth/*`, `/health`, `/metrics` |
| Tokens | JWT. Access token lives 15 minutes, refresh token 7 days (`/auth/refresh`) |
| Roles | `user` and `admin`. Admin routes answer `403` to a normal user. Admins are promoted by phone from `ADMIN_PHONES` when the backend starts |
| Rate limit | `RATE_LIMIT_PER_MIN` requests per minute (default 60): per user on protected routes, per IP on `/auth/*`. Over the limit: `429` |
| Errors | `{"error": "<short English text>"}`. Clients show their own text chosen by the status code |
| Phone numbers | Kazakhstan numbers. Registration and login accept `+7XXXXXXXXXX`, `8XXXXXXXXXX` or `7XXXXXXXXXX`, also with spaces, dashes or brackets, and store `+7XXXXXXXXXX`, so `8 705 …` and `+7 705 …` are one account. Anything else → `400` |
| Verdicts | `safe` (probability < 0.45), `suspicious` (0.45–0.80), `scam` (≥ 0.80) |

Status codes used: `200` OK, `201` created, `204` deleted, `400` invalid input (also a path or query value with `%00` or invalid UTF-8), `401` missing/invalid token or
wrong credentials, `403` not an admin, `404` not found, `409` phone already registered,
`429` rate limit, `500` server or ML failure (the ML call has a 3 s deadline).

## Health and metrics

| Method and path | Auth | Answer |
|---|---|---|
| `GET /health` | — | `200 {"status":"ok"}`; `503 {"status":"degraded","database":"down"}` when PostgreSQL does not answer |
| `GET /metrics` | — | Prometheus metrics. Must not be exposed publicly: close it on the reverse proxy (risk R14) |

## Authentication

### `POST /api/v1/auth/register`

```json
{"phone": "+77001234567", "password": "secret123", "name": "Aigerim", "locale": "kk"}
```

| Field | Rule |
|---|---|
| `phone` | required; see *Phone numbers* above |
| `password` | required; 6–72 **bytes** (bcrypt limit; a Cyrillic letter takes 2 bytes); not only spaces |
| `name` | optional; up to 100 characters |
| `locale` | optional; `kk`, `ru` or `en` |

`201` → `{"access_token": "...", "refresh_token": "...", "expires_in": 900}`.
Errors: `400` invalid input, `409` phone already registered.

### `POST /api/v1/auth/login`

`{"phone": "...", "password": "..."}` → `200` with the same token pair. `401` on a wrong phone or
password (one message for both, so the API does not reveal which phones exist).

### `POST /api/v1/auth/refresh`

`{"refresh_token": "..."}` → `200` with a new token pair. `401` if the token is invalid or expired.

## SMS

### `POST /api/v1/sms/check`

```json
{"text": "Служба безопасности банка, назовите код из смс", "source_number": "+77770001100"}
```

| Field | Rule |
|---|---|
| `text` | required; up to 4,000 characters; not empty after trimming spaces; no NUL character — otherwise `400` |
| `source_number` | optional; up to 32 characters; the sender's number, used for its reputation |

`200` →

```json
{
  "message_id": "6f1c…",
  "verdict": "scam",
  "probability": 0.94,
  "category": "fake_bank",
  "triggers": ["служба безопасности", "код из смс"],
  "advice": "…",
  "model_version": "baseline-tfidf-logreg-v1"
}
```

The message and its verdict are stored in the user's history. When the verdict is `scam` and `source_number` is given, the reputation of that number grows **once per user**: a repeated check of the same number by the same user does not raise it again, so one account cannot make a number dangerous alone.

### `POST /api/v1/sms/check/batch`

Used by the Android inbox scan. `{"messages": [{"external_id": "42", "text": "...", "source_number": "..."}]}`,
1–100 items. `200 {"results": [...]}`: one result per item in the same order, each with the fields
of a single check plus `external_id`. An item that fails — also a blank text or one with a NUL
character — carries `"error"` instead of a verdict; the rest of the batch is still answered.

## Number reputation

### `GET /api/v1/numbers/{number}/risk`

`200 {"number": "+77770001100", "reports_count": 3, "risk_score": 0.65, "last_reported": "…", "known": true}`.
An unknown number answers `known: false` with zeros. The Android call-screening service uses this
endpoint to warn about a risky caller.

## Feedback

### `POST /api/v1/reports`

`{"message_id": "<uuid of a checked message>", "feedback": "confirmed" | "false_positive"}` → `201 {"id": "..."}`.
`400` for a malformed id or feedback value, `404` if the message is not the caller's.
One feedback per user and message: a new request replaces the stored one, and the sender's reputation moves only when the feedback actually changes (`confirmed` raises it, `false_positive` lowers it).

## History

| Method and path | Answer |
|---|---|
| `GET /api/v1/history?channel=sms&limit=50` | `200 {"items": [...]}`: the caller's checks, newest first. `limit` 1–200 (default 50). Each item: `id, channel, text, source_number, probability, verdict, category, triggers, created_at` |
| `GET /api/v1/history/summary?days=7` | `200 {"since", "checked", "scam", "suspicious", "threats": [up to 3 latest threats]}`. `days` 1–90, otherwise `400` |

Call sessions are stored (`call_sessions`) but are not returned by `/history` yet (FR-16).

## Calls

### `POST /api/v1/call/analyze`

Offline analysis of a recorded or pasted transcript: `{"transcript": "..."}` (≤ 20,000 characters).
`200 {"session_id", "verdict", "probability", "category", "triggers", "advice", "alert"}`; `alert` is
true at probability ≥ 0.80. The session is stored. Audio is never accepted.

### `GET /ws/call` (WebSocket)

Live analysis during a call on speakerphone. Authenticate with `?token=<access_token>` or the
`Authorization` header; without a valid token the server answers `401` before the upgrade.

- Client → server, one frame per recognised phrase: `{"text": "…"}`.
- Server → client after every phrase: `{"verdict", "probability", "category", "triggers", "advice", "alert"}`.
  The server classifies the last 600 characters of the transcript (sliding window).
- When the socket closes, the server stores the session: transcript, maximum probability and
  whether an alert was raised.

The phone turns speech into text with the platform recogniser; SaqBol sends and stores text only.

## Consent and deletion of data

Law No. 94-V asks the operator to prove consent and to delete personal data on request (NFR-12, NFR-13).

| Method and path | Answer |
|---|---|
| `POST /api/v1/consents` | `{"text_version": "2026-12-22", "scope": "messages_and_calls"}` → `201 {"id", "text_version", "scope", "recorded_at"}`. The app sends it once per account and version of the consent text; the time is the server's |
| `GET /api/v1/consents` | `200 {"items": [...]}`: the caller's consent records, newest first |
| `DELETE /api/v1/history/{id}` | `204`. Deletes one of the caller's checked messages with its verdict and feedback; the caller's report on the sender number is rebuilt from what is left. `404` for another user's or a missing message, `400` for a non-UUID id |
| `DELETE /api/v1/account` | `204`. Deletes the account and everything stored for it (messages, verdicts, feedback, call sessions, number reports, consent records); every number the user reported is recounted. The refresh token stops working at once; the access token expires within 15 minutes |

Retention: checked messages and call sessions older than `RETENTION_DAYS` (default 365, 0 = keep)
are deleted at start and once a day. Number reports stay: they hold no message text.

The request log names the route (`/api/v1/numbers/:number/risk`), never the raw path, so phone
numbers from lookups do not reach the server log.

## Admin (role `admin`)

| Method and path | Answer |
|---|---|
| `GET /api/v1/admin/metrics` | `200 {"total_users", "total_messages", "scam_messages", "suspicious_messages", "alerted_call_sessions", "category_distribution": [{"name", "count"}]}` |
| `GET /api/v1/admin/messages?verdict=scam&limit=50` | `200 {"items": [...]}`: latest messages of all users; phone numbers of users are masked in the dashboard. `verdict` optional, `limit` 1–200 |
| `GET /api/v1/admin/model-versions` | `200 {"items": [{"id", "name", "metrics", "trained_at"}]}` |
| `POST /api/v1/admin/model-versions` | `{"name": "...", "metrics": "<JSON object as text>"}` → `201`. Registers a model version for the dashboard. `metrics` that is not a JSON object → `400` |

## Internal: ML service

Not reachable by clients. gRPC service `ScamClassifier` (package `ml.v1`) on port 9090 (`Classify`, `ClassifyStream`) and a
debug REST API on port 8000 (`GET /health`, `GET /model`, `POST /classify`, `GET /metrics`).
Contract: [`saqbol-backend/proto/ml/v1`](../saqbol-backend/proto/ml/v1).
