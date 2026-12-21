# Architecture Decision Records

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-ml-service-behind-grpc.md) | ML is a separate service behind the backend, connected by gRPC | Accepted |
| [0002](0002-baseline-and-transformer.md) | Simple model now, XLM-RoBERTa only if it is better on real SMS | Accepted |
| [0003](0003-restore-disguised-text.md) | Disguised text is restored in the ML service before classification | Accepted, SAQ-100 |

Older decisions without a record are listed in [07-architecture.md](../07-architecture.md#77-architectural-decisions).
