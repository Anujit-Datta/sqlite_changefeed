# Concurrency results (M1)

| | |
|---|---|
| **Status** | Evidence for review. The proposals in section 4 were accepted by the owner on 2026-12-28 (decision D-16). |
| **Date** | 2026-12-24 |
| **Plan** | [Milestone M1](../plans/milestone-m1.md), experiments E4 and E7 |
| **Raw results** | [`experiments/m1-device-probe/results/e4-e7/`](../../experiments/m1-device-probe/results/e4-e7/) (runs, jobs and SHA-256 in [`PROVENANCE.md`](../../experiments/m1-device-probe/results/e4-e7/PROVENANCE.md)) |
| **Code** | [`suite_suppression.dart`](../../experiments/m1-device-probe/lib/src/suite_suppression.dart), [`suite_grouping.dart`](../../experiments/m1-device-probe/lib/src/suite_grouping.dart) |

This document checks two parts of the
[transactions and concurrency spec](../specs/transaction-and-concurrency.md)
that M0 left as assumptions: remote-apply suppression (FR-024, risk R-10)
and the transaction grouping candidate (FR-025, risk R-11, question Q-05).

## 1. Environments

The same environments as experiments E1 to E3: Android API 24, 28, 30, 33,
34, 35 and 36 `google_apis` x86_64 emulators (SQLite 3.9.2 to 3.44.3), iOS
18.5 and 26.5 simulators (SQLite 3.43.2 and 3.51.0) and the Linux host
through `sqflite_common_ffi` (SQLite 3.55.0). Flutter 3.50.4, `sqflite`
2.4.8, GitHub Actions. Each result file's `environment` block records the
details.

Unless a table says otherwise, a result held on every environment.

## 2. E4: remote-apply suppression

The design under test is in the
[trigger design, section 4](../specs/sqlite-trigger-design.md#4-suppression-for-remote-apply-fr-024):
a single-row `_cf_context` table holds a `suppress` flag; capture triggers
check it in their `WHEN` clause; a remote-apply scope sets the flag,
applies the remote rows and clears the flag inside one write transaction.
The claim (FR-024, R-10) is that no other connection's write can be
suppressed by mistake.

| Probe | Scenario | Android API 24 to 36 | iOS | Linux |
|---|---|---|---|---|
| S01 | Scope, then a local write | Remote rows not captured; local write captured | Same | Same |
| S02 | Error inside the scope | Rollback restores the flag to 0 and removes the remote row | Same | Same |
| S03 | **Fault injection:** the scope commits without clearing the flag | Flag stays 1; **the next local write is silently not captured** | Same | Same |
| S04 | A second `Database` on the same file writes while the scope is open (rollback journal and WAL) | Second write **fails with `SQLITE_BUSY`** after its 5 s busy timeout; the scope's commit waits until then | Second write waits, succeeds after the scope commits, **and is captured** | Second write fails with `SQLITE_BUSY` after about 60 ms |
| S05 | The same `Database` writes outside the open scope's transaction | sqflite queues the write until the scope commits; captured | Same | Same |
| S06a | WAL: a second connection runs `BEGIN` and reads before the scope, writes after it | Android runs a raw `BEGIN` as `BEGIN IMMEDIATE`, so the second connection holds the write lock; the scope fails with `SQLITE_BUSY`; the local write is captured | Local write refused with `SQLITE_BUSY_SNAPSHOT` (517) | Same as iOS |
| S06b | WAL: as S06a, but the old snapshot is held by an open read cursor | The local write succeeds and is captured (Android reads the cursor's rows into a window, so no snapshot is held) | Refused with 517 | Same as iOS |
| S07 | Alternative: the flag in a connection-local TEMP table | Trigger is created, but **every application write then fails** with `no such table: main.cf_local` | Same | Same |

**Answer: the flag design is correct under concurrency on every
environment.** In every interleaving the other connection's write was
either captured or refused with an error; none was silently suppressed. The
single-writer rule and SQLite's snapshot checks do the work the design
relies on.

**The real risk is S03.** A scope that commits with the flag still set
silently stops capture for every later write, on every platform. A TEMP
table cannot replace the shared flag (S07).

**A second finding concerns `sqflite` on Android.** All `Database` objects
in an app share one native worker thread by default (the plugin's
`androidThreadCount` is 1). When a second `Database` on the same file waits
for the write lock, it blocks that thread, so the transaction holding the
lock cannot continue until the waiting statement gives up (S04, about 5.4 s
in every Android run). This is not specific to capture, but an adapter that
opened its own second connection would trigger it.

## 3. E7: transaction grouping candidate

Candidate from question Q-05: the adapter's transaction wrapper sets
`_cf_context.tx` to a new number at the start of each write transaction it
runs and back to `NULL` before commit; capture triggers copy it into
`_cf_changes.tx_id`.

| Probe | Scenario | Result on every environment |
|---|---|---|
| G01 | Two wrapped transactions across two tables, and one unwrapped write between them | Events of each wrapped transaction share one id (1, then 2); the unwrapped write has `NULL` |
| G02 | A wrapped transaction is rolled back | The counter rolls back with it, so the next transaction reuses the number; the rolled-back transaction left no events, so committed ids stay unique and ordered |
| G03 | A savepoint is rolled back inside a wrapped transaction | Remaining events keep the outer id |
| G04 | A write on a second connection after a wrapped transaction | `NULL` |
| G05 | **Fault injection:** the wrapper commits without clearing `tx` | The next unwrapped write is **silently given the previous transaction's id** |
| G06 | 5,000 inserts in one transaction, with and without the `tx` subquery (median of 7) | Linux: 61.4 ms without, 63.0 ms with. On devices the runs (debug build) varied more between repetitions than between the two variants. Indicative only. |

**Answer: FR-025 is feasible for writes made through the adapter.** Groups
are exact for wrapped transactions, including savepoints and rollbacks,
and writes from other code are honestly marked as ungrouped (`NULL`). It
needs no SQLite feature beyond the floor. Like suppression, it is only as
safe as the wrapper's clean-up (G05).

## 4. Consequences for the design (proposals)

1. **One guarded scope for both flags.** The adapter's transaction wrapper
   should set and clear `suppress` and `tx` in the same transaction, clear
   them in a `finally` path before commit, and roll back instead of
   committing if clearing fails (S03, G05).
2. **Detect a stuck flag.** On open, and in `doctor`, the adapter should
   check that `suppress = 0` and `tx IS NULL` when no scope is running, and
   report a typed error otherwise.
3. **One connection per database file.** The adapter should use the
   application's `Database` (the default `singleInstance: true`) and never
   open a second one to the same file, and the documentation should explain
   the Android worker-thread effect (S04).
4. **Wording of FR-025.** Events written outside the adapter carry no group
   id; consumers must treat `NULL` as "group unknown", not as a group of one.

## 5. Decision request D-16

**D-16: suppression and grouping design (blocks: M2 core and M3 adapter).**
Recommendation: keep the `_cf_context` flag for FR-024 and adopt the
counter candidate for FR-025, with the four proposals in section 4. The
alternative for grouping was deferring FR-025 (P1) past 1.0.

**Decided 2026-12-28:** the owner accepted the recommendation ("Accept
all"). The risk register changes below are applied in this pull request:

- R-10: validated on every M1 environment; residual risk is a scope that
  commits with the flag set (S03), mitigated by proposals 1 and 2.
- R-11: candidate validated (G01 to G05); same residual risk (G05).
- New: a second `Database` on the same file in an Android app blocks
  sqflite's shared native thread while it waits for the lock (S04).

## 6. Gaps

- Physical devices were not tested; all Android results are from x86_64
  emulators.
- Writes from another process (for example a background service) were not
  tested; S04 and S06 use a second connection in the same app.
- G06 compares cost in debug builds on devices; the benchmark experiment
  E6 measures cost properly.
