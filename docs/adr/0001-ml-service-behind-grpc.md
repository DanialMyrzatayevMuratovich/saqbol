# ADR 0001. ML is a separate service behind the backend

**Status:** accepted, July 2026. **Requirements:** NFR-1, NFR-3, NFR-4, NFR-5.

## Context
The backend holds many connections, and the model needs Python libraries. Message texts are private.

## Options
| Option | Pros | Cons |
|---|---|---|
| A. One Python application | Simple deployment | Weak for many call streams; a heavy model blocks other requests |
| B. Clients call the ML service directly | One step less | Two open services; login and limits must be written twice |
| **C. Go backend → gRPC → ML service** | One open door; strict contract; services are scaled separately | One more container; harder to debug |

## Decision
Option C. The ML service has no open port in the target deployment.

## Consequences
- The model can be changed without changes in the apps.
- A change of the `.proto` file needs an update of two services.
- For debugging the ML service has a small REST interface, closed from outside.
- If the ML service is down, an SMS check does not work. The app shows an error (TC-46).
