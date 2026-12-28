# Transactions and concurrency

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-004, FR-005, FR-024, FR-025, NFR-001 to NFR-003 |
| **Related** | [ADR-0006](../adr/0006-adapter-owns-connections-and-transactions.md), [ADR-0008](../adr/0008-connection-model.md) |

## 1. Atomicity

Capture triggers run inside the statement that fired them, which runs inside
its transaction (explicit, or the implicit transaction of an autocommit
statement). Therefore a change event commits or rolls back with its write.
Host probes P02 and P03 confirm this for rollback and savepoints on SQLite
3.45.1; the conformance suite must confirm it per adapter.

## 2. Ordering across connections

SQLite allows at most one write transaction on a database file at a time, in
both rollback-journal and WAL modes. Since sequence numbers are assigned by
`AUTOINCREMENT` while the writer holds the write lock, sequence order equals
commit order across connections and processes (FR-005).

## 3. Reads and the writer

- In WAL mode, readers do not block the writer. A consumer reading the log
  sees a consistent snapshot as of its read transaction.
- In rollback-journal mode, a long read can delay commits. Consumers should
  read in bounded pages (FR-016).
- WAL "is persistent; after being set it stays in effect across multiple
  database connections" (sqlite.org, PRAGMA journal_mode). The product does
  not change the journal mode; it reports it in diagnostics.

## 4. Acknowledge and compaction

Acknowledgement updates `_cf_cursors` in a short write transaction.
Compaction deletes acknowledged events in bounded batches, each in its own
transaction, to avoid holding the write lock for long. Compaction never
resets `sqlite_sequence`.

## 5. Remote apply

The remote-apply scope ([trigger design, section 4](sqlite-trigger-design.md#4-suppression-for-remote-apply-fr-024))
must run inside the same write transaction as the writes it suppresses.
Correctness depends on the single-writer rule above.

## 6. Busy handling

When another connection holds the write lock, SQLite returns `SQLITE_BUSY`
unless a busy handler waits. The busy timeout "sets a busy handler that sleeps
for a specified amount of time when a table is locked" (sqlite.org). The
product does not override the app's busy settings; product operations
(install, compaction) surface `SQLITE_BUSY` as a typed, retryable error
([error model](error-model.md)).

## 7. Isolates and processes

| Scenario | Capture | Change signal |
|---|---|---|
| Writes on the adapter's connection | Captured | Signalled |
| Writes on another connection in the same isolate or another isolate | Captured (triggers are in the file) | Not signalled unless the app forwards a signal |
| Writes from another process (for example a native extension or background service) | Captured | Not signalled |
| Writes from a SQLite build or tool that opens the file without the app's settings | Captured, except settings-dependent cases such as FR-013 | Not signalled |

## 8. Open questions

| ID | Question |
|---|---|
| Q-02 | Does sqflite use more than one native connection per `Database` in any configuration, and can the adapter configure all of them? **Answered in M1:** one connection per `Database`, except that `androidWalEnabled` lets Android use pooled readers ([results](../testing/compatibility-results.md#6-q-02-connection-model-and-recursive_triggers-e3)). |
| Q-05 | How should transaction grouping (FR-025) be implemented without a transaction identifier from SQLite? Candidate: a counter in `_cf_context` incremented by the adapter at the start of each write transaction it runs, with `NULL` for writes from other code. |
