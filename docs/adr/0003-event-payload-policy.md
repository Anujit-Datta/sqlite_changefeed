# ADR-0003: Event payload policy

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-011, FR-012, NFR-005, NFR-006, SEC-004, SEC-005

## Context

The charter (Section 5.2) asks to compare primary-key-only events, full row
snapshots, before/after snapshots and a hybrid. Multiple updates can happen
before a consumer reads a row, so key-only events cannot reconstruct
intermediate states. Larger payloads cost write time, storage, and copies of
personal data.

## Options considered

| Option | Fidelity | Cost | Privacy exposure |
|---|---|---|---|
| Key only | Latest-state signal only | Lowest | Lowest |
| After-image | Every committed state reconstructable | Medium | Medium |
| Before and after | Also supports diffs, audit, conflict checks on the server | Highest | Highest |
| Hybrid: policy per table | Chosen per table | Chosen per table | Chosen per table |

## Decision

Hybrid. Each monitored table has a policy, `keys`, `after` or `full`, with
`after` as the default, plus per-table column exclusion. Events state their
policy implicitly through which fields are present.

Default `after` because the main use case is uploading local changes to a
backend, where the new values are needed, and the old values are usually
known to the server.

## Consequences

- The event model is a mutation log for `after` and `full`, and a latest-state
  invalidation signal for `keys` ([change event model](../specs/change-event-model.md)).
- Changing a policy regenerates the table's triggers; existing events keep
  their original shape.

## Risks

R-02 (write amplification), R-09 (large values), R-14 (sensitive payload
retention).

## Validation

Benchmark per policy (NFR-005); the owner accepted `after` as the default on 2026-12-23 (D-03).
