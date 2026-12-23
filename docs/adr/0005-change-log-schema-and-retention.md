# ADR-0005: Change-log schema, sequencing, acknowledgement and retention

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-005, FR-016, FR-017, FR-018, SEC-005

## Context

Consumers track progress with a sequence cursor. If a sequence number is ever
reused, a consumer can skip or repeat events. Host probe P14 showed that after
deleting the newest rows, a plain `INTEGER PRIMARY KEY` reissued `2`, while
`AUTOINCREMENT` issued `4`. sqlite.org: AUTOINCREMENT's purpose "is to prevent
the reuse of ROWIDs from previously deleted rows", and it "imposes extra CPU,
memory, disk space, and disk I/O overhead".

## Options considered

1. Plain rowid sequence: fastest, but reuse after compaction of the newest
   events is possible.
2. `AUTOINCREMENT` sequence: never reused; small cost per insert.
3. Separate counter table maintained by triggers: same guarantee, more SQL per
   write, more contention.

For retention:

a. Delete on acknowledgement automatically.
b. Keep until acknowledged; compaction is explicit; optional limits report
   but never delete unacknowledged events.
c. Time-based deletion regardless of acknowledgement.

## Decision

- Sequence: option 2, `seq INTEGER PRIMARY KEY AUTOINCREMENT`.
- Retention: option b. Named consumers have cursors in `_cf_cursors`;
  compaction deletes events acknowledged by every registered consumer; limits
  produce warnings (DX-010). Deleting unacknowledged events is never
  automatic.

## Consequences

- No data loss from retention without an explicit, future, owner-approved
  option.
- Unbounded growth is possible when no consumer runs; diagnostics make it
  visible.

## Risks

R-02 (growth), R-14 (privacy: data kept longer than the app expects).

## Validation

Integration tests for monotonicity after compaction; owner decision D-08 (2026-12-23): keep until every consumer acknowledges.
