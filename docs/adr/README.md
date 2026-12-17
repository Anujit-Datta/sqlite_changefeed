# Architecture decision records

Each ADR records one material decision: context, options considered, the
proposed decision, consequences, risks, status and date. Every ADR in this
folder is **Proposed** until the repository owner approves it. An approved
ADR is changed only by a new ADR that supersedes it.

| ADR | Title | Status | Decision request |
|---|---|---|---|
| [0001](0001-package-naming-and-monorepo-layout.md) | Package naming and monorepo layout | Proposed | D-02 |
| [0002](0002-trigger-based-capture.md) | Trigger-based capture instead of update hooks or sessions | Proposed | — |
| [0003](0003-event-payload-policy.md) | Event payload policy | Proposed | D-03 |
| [0004](0004-row-identity-and-keys.md) | Row identity, composite keys and tables without a primary key | Proposed | D-06 |
| [0005](0005-change-log-schema-and-retention.md) | Change-log schema, sequencing, acknowledgement and retention | Proposed | D-08 |
| [0006](0006-adapter-owns-connections-and-transactions.md) | Adapters own connections and transaction boundaries | Proposed | — |
| [0007](0007-trigger-lifecycle.md) | Trigger installation, upgrade, removal and verification | Proposed | — |
| [0008](0008-connection-model.md) | Single versus multiple database connections | Proposed | D-04 |
| [0009](0009-cli-implementation-and-protocol.md) | CLI implementation and machine-readable protocol | Proposed | D-02 |
| [0010](0010-new-app-api-separate-and-deferred.md) | New-app query builder as a separate, deferred package | Proposed | — |
| [0011](0011-no-rust-in-core.md) | No Rust in the core | Proposed | — |
| [0012](0012-value-encoding-in-triggers.md) | Value encoding inside triggers | Proposed, pending M1 evidence | D-11 |

Decision requests (`D-xx`) are listed in
[`docs/project/decision-log.md`](../project/decision-log.md).

## Template

```markdown
# ADR-NNNN: Title

- **Status:** Proposed | Accepted | Superseded by ADR-XXXX | Rejected
- **Date:** YYYY-MM-DD
- **Deciders:** repository owner
- **Requirements:** FR-..., NFR-...

## Context
## Options considered
## Decision (proposed)
## Consequences
## Risks
## Validation
```
