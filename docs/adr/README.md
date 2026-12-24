# Architecture decision records

Each ADR records one material decision: context, options considered, the
proposed decision, consequences, risks, status and date. ADRs 0001 to 0011
were accepted by the repository owner on 2026-12-23 (decision D-13). ADR-0012 stays
**Proposed** until the M1 evidence it depends on exists. An approved
ADR is changed only by a new ADR that supersedes it.

| ADR | Title | Status | Decision request |
|---|---|---|---|
| [0001](0001-package-naming-and-monorepo-layout.md) | Package naming and monorepo layout | Accepted | D-02 |
| [0002](0002-trigger-based-capture.md) | Trigger-based capture instead of update hooks or sessions | Accepted | — |
| [0003](0003-event-payload-policy.md) | Event payload policy | Accepted | D-03 |
| [0004](0004-row-identity-and-keys.md) | Row identity, composite keys and tables without a primary key | Accepted | D-06 |
| [0005](0005-change-log-schema-and-retention.md) | Change-log schema, sequencing, acknowledgement and retention | Accepted | D-08 |
| [0006](0006-adapter-owns-connections-and-transactions.md) | Adapters own connections and transaction boundaries | Accepted | — |
| [0007](0007-trigger-lifecycle.md) | Trigger installation, upgrade, removal and verification | Accepted | — |
| [0008](0008-connection-model.md) | Single versus multiple database connections | Accepted | D-04 |
| [0009](0009-cli-implementation-and-protocol.md) | CLI implementation and machine-readable protocol | Accepted | D-02 |
| [0010](0010-new-app-api-separate-and-deferred.md) | New-app query builder as a separate, deferred package | Accepted | — |
| [0011](0011-no-rust-in-core.md) | No Rust in the core | Accepted | — |
| [0012](0012-value-encoding-in-triggers.md) | Value encoding inside triggers | Proposed; M1 evidence complete, owner decision pending | D-11, D-17 |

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
