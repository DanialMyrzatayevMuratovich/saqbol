# Dependencies and licences

SaqBol's own code and documents are under the [MIT License](../LICENSE). The direct dependencies
below were checked on 22 December 2026 from the licence files of the installed packages (Go module
cache, pub cache, `node_modules`, Python package metadata). Every licence is permissive and allows
use in this project; their notices must be kept when the software is redistributed.
Transitive dependencies are not listed; `go mod`, `pip`, `flutter pub deps` and `npm ls` show them.

## Backend (`saqbol-backend/go.mod`)

| Module | Version | Licence |
|---|---|---|
| github.com/gin-gonic/gin | 1.10.0 | MIT |
| github.com/golang-jwt/jwt/v5 | 5.2.1 | MIT |
| github.com/gorilla/websocket | 1.5.3 | BSD-2-Clause |
| github.com/jackc/pgx/v5 | 5.7.1 | MIT |
| github.com/prometheus/client_golang | 1.20.5 | Apache-2.0 |
| github.com/redis/go-redis/v9 | 9.7.0 | BSD-2-Clause |
| golang.org/x/crypto (bcrypt) | 0.28.0 | BSD-3-Clause |
| google.golang.org/grpc | 1.67.1 | Apache-2.0 |
| google.golang.org/protobuf | 1.34.2 | BSD-3-Clause |

## ML service (`saqbol-ml/requirements.txt`)

| Package | Version | Licence |
|---|---|---|
| fastapi | 0.115.0 | MIT |
| uvicorn | 0.30.6 | BSD-3-Clause |
| grpcio, grpcio-tools | 1.66.1 | Apache-2.0 |
| scikit-learn | 1.5.2 | BSD-3-Clause |
| joblib | 1.4.2 | BSD-3-Clause |
| numpy | 1.26.4 | BSD-3-Clause |
| pydantic | 2.9.2 | MIT |
| prometheus-client | 0.21.0 | Apache-2.0 |

## Mobile app (`saqbol-mobile/pubspec.yaml`)

| Package | Constraint | Licence |
|---|---|---|
| flutter (SDK) | 3.41.5 | BSD-3-Clause |
| flutter_riverpod | ^2.6.1 | MIT |
| dio | ^5.7.0 | MIT |
| flutter_secure_storage | ^9.2.2 | BSD-3-Clause |
| intl | ^0.20.2 | BSD-3-Clause |
| web_socket_channel | ^3.0.1 | BSD-3-Clause |
| speech_to_text | ^7.0.0 | BSD-3-Clause |
| another_telephony | ^0.4.0 | MIT |
| permission_handler | ^11.3.1 | MIT |
| flutter_local_notifications | ^17.2.3 | BSD-3-Clause |
| cupertino_icons | ^1.0.8 | MIT |

## Web dashboard (`saqbol-web/package.json`)

| Package | Version | Licence |
|---|---|---|
| next | 16.2.10 | MIT |
| react, react-dom | 19.2.4 | MIT |
| recharts | 2.15.4 | MIT |
| tailwindcss (build) | 4 | MIT |
| typescript (build) | 5 | Apache-2.0 |

## Data, models and services

| Item | Terms | Where it is described |
|---|---|---|
| Kazakh rows from [Yerassyl04/Spam-kazakh](https://github.com/Yerassyl04/Spam-kazakh) | No licence published: the author keeps all rights; used for research only, to be replaced or cleared (SAQ-83) | [Dataset card](12-dataset-card.md) |
| Template and team-written rows, English translations | Team's own, MIT | [Dataset card](12-dataset-card.md) |
| Real SMS collected with consent | Not published; kept outside the public repository | [Verification plan](09-verification-plan.md) |
| XLM-RoBERTa (`xlm-roberta-base`, experiment only) | MIT | [ADR 0002](adr/0002-baseline-and-transformer.md) |
| Speech recognition | The phone's own recogniser (Google on Android, Apple on iOS), under the platform terms; SaqBol receives text only | [Architecture](07-architecture.md) |
