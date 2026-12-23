# ADR-0002: Trigger-based capture instead of update hooks or sessions

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-001 to FR-010, NFR-001, NFR-007

## Context

The product must record committed row changes durably, atomically, in order,
for writes from any code path, on old Android SQLite builds.

## Options considered

1. **Dart-level interception** (wrap the wrapper's `insert`, `update`, ...).
   - Misses raw SQL routed elsewhere, other connections, other processes and
     SQL-side effects (cascades, app triggers). Requires every call site to use
     the wrapper. Rejected.
2. **SQLite update hook** (`sqlite3_update_hook`, exposed by `package:sqlite3`
   as `CommonDatabase.updates`).
   - sqlite.org: "The update hook is not invoked when WITHOUT ROWID tables are
     modified", nor "when conflicting rows are deleted because of an ON
     CONFLICT REPLACE clause", nor "when rows are deleted using the truncate
     optimization"; and the callback "must not do anything that will modify
     the database connection". It reports only a rowid, per connection, in
     memory. It cannot write an atomic log. Not exposed by sqflite. Rejected
     as a capture mechanism; may still be used by adapters as a change signal.
3. **SQLite session extension.**
   - Needs `SQLITE_ENABLE_SESSION` and `SQLITE_ENABLE_PREUPDATE_HOOK`,
     monitors "a single sqlite3* database handle", and ignores rows with NULL
     primary-key values (sqlite.org). Not available through sqflite on system
     SQLite (assumption). Rejected for P0.
4. **Persistent AFTER row triggers writing to a log table.**
   - Run inside the writing statement's transaction (atomic), fire for every
     connection and process that writes the file, work on `WITHOUT ROWID`
     tables, and need only long-standing SQL. Costs: write amplification and
     schema coupling (migrations), plus the REPLACE caveat.

## Decision

Option 4. Capture uses persistent (non-TEMP) AFTER INSERT, UPDATE and DELETE
triggers that insert into `_cf_changes`. TEMP triggers are not used because
they fire only for the creating connection (host probe P09).

## Consequences

- Capture covers writes from other connections (host probe P08) and
  `WITHOUT ROWID` tables (P06), and is atomic (P02, P03).
- Every captured write costs at least one extra insert (P15 indicates about
  4x for full JSON snapshots on bulk inserts; to be benchmarked).
- Schema migrations must cooperate with triggers (P12, P13; FR-023).
- REPLACE deletions need `recursive_triggers` (P04; FR-013, ADR-0008).

## Risks

R-01 (missed writes), R-02 (write amplification), R-05 and R-06
(recursive triggers), R-07 (schema drift).

## Validation

Conformance suite on every adapter (FR-027); benchmarks (NFR-005).
