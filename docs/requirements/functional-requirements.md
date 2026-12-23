# Functional requirements

| | |
|---|---|
| **Status** | All requirements `approved` (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

Requirements follow the format in [product requirements](product-requirements.md#4-requirement-format-and-lifecycle). Evidence labelled "host probe" refers to [`experiments/m0-trigger-probe/RESULTS.md`](../../experiments/m0-trigger-probe/RESULTS.md): it shows behaviour of one host SQLite build and does not verify any requirement.

## Summary

| ID | Title | Priority | Status |
|---|---|---|---|
| [FR-001](#fr-001-capture-insert) | Capture INSERT | P0 | approved |
| [FR-002](#fr-002-capture-update) | Capture UPDATE | P0 | approved |
| [FR-003](#fr-003-capture-delete) | Capture DELETE | P0 | approved |
| [FR-004](#fr-004-atomic-coupling-of-writes-and-events) | Atomic coupling of writes and events | P0 | approved |
| [FR-005](#fr-005-monotonic-never-reused-sequence) | Monotonic, never-reused sequence | P0 | approved |
| [FR-006](#fr-006-versioned-event-schema) | Versioned event schema | P0 | approved |
| [FR-007](#fr-007-primary-key-identification) | Primary key identification | P0 | approved |
| [FR-008](#fr-008-tables-without-a-declared-primary-key) | Tables without a declared primary key | P0 | approved |
| [FR-009](#fr-009-without-rowid-tables) | WITHOUT ROWID tables | P0 | approved |
| [FR-010](#fr-010-objects-that-are-not-captured) | Objects that are not captured | P0 | approved |
| [FR-011](#fr-011-payload-policy-per-table) | Payload policy per table | P0 | approved |
| [FR-012](#fr-012-blob-and-large-values) | BLOB and large values | P0 | approved |
| [FR-013](#fr-013-replace-conflict-deletions) | REPLACE conflict deletions | P0 | approved |
| [FR-014](#fr-014-no-op-update-filtering) | No-op update filtering | P1 | approved |
| [FR-015](#fr-015-coexistence-with-application-triggers) | Coexistence with application triggers | P0 | approved |
| [FR-016](#fr-016-ordered-paginated-reads) | Ordered, paginated reads | P0 | approved |
| [FR-017](#fr-017-acknowledgement-and-compaction) | Acknowledgement and compaction | P0 | approved |
| [FR-018](#fr-018-retention-limits) | Retention limits | P1 | approved |
| [FR-019](#fr-019-in-process-change-signal) | In-process change signal | P1 | approved |
| [FR-020](#fr-020-idempotent-installation) | Idempotent installation | P0 | approved |
| [FR-021](#fr-021-verification) | Verification | P0 | approved |
| [FR-022](#fr-022-clean-uninstall) | Clean uninstall | P0 | approved |
| [FR-023](#fr-023-schema-changes) | Schema changes | P0 | approved |
| [FR-024](#fr-024-suppressing-capture-of-remote-changes) | Suppressing capture of remote changes | P0 | approved |
| [FR-025](#fr-025-transaction-grouping) | Transaction grouping | P1 | approved |
| [FR-026](#fr-026-sqflite-adapter) | sqflite adapter | P0 | approved |
| [FR-027](#fr-027-adapter-conformance-suite) | Adapter conformance suite | P0 | approved |
| [FR-028](#fr-028-packagesqlite3-and-drift-adapters) | package:sqlite3 and Drift adapters | P1 | approved |
| [FR-030](#fr-030-read-only-project-inspection) | Read-only project inspection | P0 | approved |
| [FR-031](#fr-031-machine-readable-output) | Machine-readable output | P0 | approved |
| [FR-032](#fr-032-integration-plan-and-questions) | Integration plan and questions | P0 | approved |
| [FR-033](#fr-033-safe-apply) | Safe apply | P0 | approved |
| [FR-034](#fr-034-reviewable-configuration-file) | Reviewable configuration file | P0 | approved |
| [FR-035](#fr-035-diagnostics-doctor-and-status) | Diagnostics: doctor and status | P0 | approved |
| [FR-036](#fr-036-deterministic-exit-codes) | Deterministic exit codes | P0 | approved |
| [FR-037](#fr-037-cli-uninstall) | CLI uninstall | P1 | approved |
| [FR-040](#fr-040-optional-dart-first-schema-and-query-api) | Optional Dart-first schema and query API | P2 | approved |

## A. Change capture

### FR-001 Capture INSERT

- **Priority:** P0
- **Status:** approved
- **Description:** When a row is inserted into a monitored table and the transaction commits, exactly one change event with operation `insert` is present in the change log.
- **Rationale:** Core purpose of the product (G-01).
- **Acceptance criteria:**
  1. After a committed single-row INSERT, the log contains one `insert` event for that table and key.
  2. A multi-row INSERT of N rows produces N events.
  3. An INSERT into an unmonitored table produces no event.
- **Verification:** Core integration test on every adapter in the conformance suite; host probe P01 (evidence only).
- **Dependencies and risks:** Depends on FR-007 (key identification). Risk R-01 (missed writes).

### FR-002 Capture UPDATE

- **Priority:** P0
- **Status:** approved
- **Description:** When a row in a monitored table is updated and the transaction commits, an `update` event is recorded for that row.
- **Rationale:** Core purpose of the product.
- **Acceptance criteria:**
  1. A committed UPDATE of one row produces one `update` event.
  2. An UPDATE that changes the primary key is recorded so that a consumer can tell the old key from the new key (see change-event model).
  3. An UPSERT that takes the `DO UPDATE` path is recorded as an `update`.
- **Verification:** Core integration tests; host probe P05 (UPSERT).
- **Dependencies and risks:** Depends on FR-007 and FR-011. Primary-key changes are a known edge case (R-03).

### FR-003 Capture DELETE

- **Priority:** P0
- **Status:** approved
- **Description:** When a row is deleted from a monitored table and the transaction commits, a `delete` event is recorded for that row.
- **Rationale:** Consumers must learn about deletions; polling cannot see them.
- **Acceptance criteria:**
  1. A committed DELETE of N rows produces N `delete` events.
  2. `DELETE FROM t` without a WHERE clause produces one event per row (SQLite disables the truncate optimization when the table has triggers).
- **Verification:** Core integration tests; host probe P07.
- **Dependencies and risks:** See FR-013 for deletions caused by REPLACE conflict resolution.

### FR-004 Atomic coupling of writes and events

- **Priority:** P0
- **Status:** approved
- **Description:** A change event is written in the same transaction as the write that caused it. A rolled-back write leaves no event; a committed write always has its event.
- **Rationale:** Without atomicity the log can contain phantom changes or miss real ones (charter Section 2, principle 4).
- **Acceptance criteria:**
  1. After ROLLBACK, neither the row change nor its event is visible.
  2. After `ROLLBACK TO` a savepoint, only events written after that savepoint are removed.
  3. Killing the process before commit leaves neither row nor event after reopening.
- **Verification:** Integration tests for rollback and savepoints; crash simulation test (NFR-003); host probes P02 and P03.
- **Dependencies and risks:** Guaranteed by SQLite's transaction semantics because triggers run inside the statement's transaction.

### FR-005 Monotonic, never-reused sequence

- **Priority:** P0
- **Status:** approved
- **Description:** Each event has a sequence number that is strictly increasing in commit order for the database file and is never reused, including after compaction.
- **Rationale:** Consumers track progress with a cursor; reuse would make them skip or repeat events.
- **Acceptance criteria:**
  1. Sequence numbers of committed events are strictly increasing.
  2. After compacting the newest events, the next event's sequence is still greater than any previously issued sequence.
  3. Sequence order matches commit order across connections (SQLite allows one writer at a time).
- **Verification:** Unit and integration tests; host probe P14 shows plain rowids can be reused while AUTOINCREMENT values are not.
- **Dependencies and risks:** Decided in ADR-0005. Depends on SQLite's single-writer model (spec: transaction-and-concurrency).

### FR-006 Versioned event schema

- **Priority:** P0
- **Status:** approved
- **Description:** Every event and the change-log schema carry an explicit format version, so consumers can detect and handle format changes.
- **Rationale:** Backend consumers (P-3) need a stable contract.
- **Acceptance criteria:**
  1. The change-log metadata records the schema version.
  2. The Dart event type exposes the payload format version.
  3. A breaking change to the event format increments the major format version and is documented in the changelog.
- **Verification:** Unit tests on serialisation; review of CHANGELOG entries.
- **Dependencies and risks:** Spec: change-event-model.

### FR-007 Primary key identification

- **Priority:** P0
- **Status:** approved
- **Description:** Each event identifies its row by the table's declared primary key, including composite keys, encoded in a stable, documented form.
- **Rationale:** Consumers need a stable identity to apply a change elsewhere.
- **Acceptance criteria:**
  1. Single-column and composite primary keys are captured in declared key order.
  2. Key values keep their SQLite storage class (integer, real, text) in the encoding.
  3. A table whose primary key cannot be determined is reported, not silently monitored (see FR-008).
- **Verification:** Unit tests for key encoding; integration tests with composite keys (host probe P06).
- **Dependencies and risks:** ADR-0004.

### FR-008 Tables without a declared primary key

- **Priority:** P0
- **Status:** approved
- **Description:** Tables without a declared primary key are rejected by default. Monitoring them requires explicit opt-in to rowid identity, with its limitations documented.
- **Rationale:** SQLite's `VACUUM` may change rowids of tables without an `INTEGER PRIMARY KEY`, so rowid is not a stable identity (sqlite.org, VACUUM).
- **Acceptance criteria:**
  1. `inspect` and `doctor` list tables without a primary key as unsupported by default.
  2. Installing capture on such a table without opt-in fails with a specific error code.
  3. With opt-in, events use the rowid and the documentation states the VACUUM limitation.
- **Verification:** CLI fixture test; core integration test.
- **Dependencies and risks:** ADR-0004. Owner decision D-06 (2026-12-23): reject by default, rowid by opt-in.

### FR-009 WITHOUT ROWID tables

- **Priority:** P0
- **Status:** approved
- **Description:** `WITHOUT ROWID` tables with a declared primary key are captured like any other table.
- **Rationale:** SQLite's update hook does not report these tables; triggers do (sqlite.org, update hook).
- **Acceptance criteria:**
  1. Insert, update and delete on a `WITHOUT ROWID` table produce events.
- **Verification:** Integration test; host probe P06.
- **Dependencies and risks:** None beyond FR-007.

### FR-010 Objects that are not captured

- **Priority:** P0
- **Status:** approved
- **Description:** Views, virtual tables, SQLite internal tables (`sqlite_%`) and the product's own tables are never monitored, and diagnostics list them as excluded with a reason.
- **Rationale:** BEFORE/AFTER triggers work only on ordinary tables (sqlite.org, CREATE TRIGGER). Reporting exclusions prevents silent gaps (charter principle 5).
- **Acceptance criteria:**
  1. `doctor --json` lists every excluded object with a reason code.
  2. Requests to monitor an excluded object fail with a specific error code.
- **Verification:** CLI and core tests.
- **Dependencies and risks:** Writes to base tables through a view are captured on the base table if it is monitored.

### FR-011 Payload policy per table

- **Priority:** P0
- **Status:** approved
- **Description:** Each monitored table has a payload policy: `keys` (primary key only), `after` (key plus new row, default proposal) or `full` (key plus old and new row). Individual columns can be excluded from payloads.
- **Rationale:** Trades event fidelity against write amplification and sensitive-data exposure (charter Section 5.2).
- **Acceptance criteria:**
  1. Each policy produces the documented payload shape for insert, update and delete.
  2. Excluded columns never appear in any payload.
  3. Changing the policy regenerates triggers and records the change in metadata.
- **Verification:** Unit tests on SQL generation; integration tests per policy.
- **Dependencies and risks:** ADR-0003. Owner decision D-03 (2026-12-23): default policy `after`.

### FR-012 BLOB and large values

- **Priority:** P0
- **Status:** approved
- **Description:** BLOB columns are encoded in payloads by a documented method or excluded; values larger than a configurable limit are replaced by a marker instead of being copied.
- **Rationale:** `json_object()` raises an error for a plain BLOB (sqlite.org JSON docs; host probe P10), which would abort the application's write.
- **Acceptance criteria:**
  1. Writing a BLOB to a monitored table never fails because of capture.
  2. BLOB values appear in payloads hex-encoded, or are omitted when the column is excluded.
  3. Values above the configured size limit are replaced by a documented marker.
- **Verification:** Integration tests with BLOB and large TEXT values.
- **Dependencies and risks:** ADR-0012 (payload encoding). Risk R-09.

### FR-013 REPLACE conflict deletions

- **Priority:** P0
- **Status:** approved
- **Description:** Rows deleted implicitly by `REPLACE` conflict resolution are either captured or reported as a known gap; the product never claims to capture them when it does not.
- **Rationale:** SQLite fires delete triggers for these rows only when recursive triggers are enabled (sqlite.org, ON CONFLICT; host probe P04).
- **Acceptance criteria:**
  1. With the adapter's recommended configuration, a REPLACE that removes a conflicting row produces a `delete` event for that row.
  2. When recursive triggers are off on a connection, `doctor` reports the gap and the documentation explains its effect.
  3. The behaviour is covered by a conformance test on every adapter.
- **Verification:** Conformance test; host probe P04 (OFF and ON).
- **Dependencies and risks:** `recursive_triggers` is a per-connection setting; whether each wrapper lets the adapter set it on every connection is unverified (R-05). Turning it on can change the behaviour of the app's own recursive triggers (R-06).

### FR-014 No-op update filtering

- **Priority:** P1
- **Status:** approved
- **Description:** Optionally suppress `update` events when no captured column changed.
- **Rationale:** SQLite fires UPDATE triggers even when values are unchanged (host probe P11); some consumers want less noise.
- **Acceptance criteria:**
  1. With filtering on, an UPDATE that sets identical values produces no event.
  2. With filtering off (default proposal), every UPDATE produces an event.
- **Verification:** Integration tests.
- **Dependencies and risks:** Uses `IS NOT` comparisons in a WHEN clause; cost to be benchmarked.

### FR-015 Coexistence with application triggers

- **Priority:** P0
- **Status:** approved
- **Description:** Capture never creates, alters or drops triggers it does not own. Its triggers and tables use a reserved, documented name prefix.
- **Rationale:** Apps may already have triggers; collisions would break them (risk R-04).
- **Acceptance criteria:**
  1. All product-owned objects use the `_cf_` prefix (proposal).
  2. Install fails with a specific error if a non-owned object already uses a reserved name.
  3. Uninstall removes only owned objects.
- **Verification:** Integration tests with pre-existing application triggers.
- **Dependencies and risks:** Spec: sqlite-trigger-design.

## B. Consuming changes

### FR-016 Ordered, paginated reads

- **Priority:** P0
- **Status:** approved
- **Description:** Consumers read events after a given sequence number, in sequence order, in pages of a requested size.
- **Rationale:** Enables upload batching and resumable processing (UC-02).
- **Acceptance criteria:**
  1. Reading after cursor C returns only events with sequence greater than C, ascending.
  2. A page never exceeds the requested size.
  3. Reads do not block writers beyond SQLite's normal locking.
- **Verification:** Unit and integration tests.
- **Dependencies and risks:** Spec: dart-api-design.

### FR-017 Acknowledgement and compaction

- **Priority:** P0
- **Status:** approved
- **Description:** Consumers acknowledge processed events up to a sequence number; acknowledged events can be deleted by compaction.
- **Rationale:** Bounds storage growth and limits how long sensitive data stays in the log.
- **Acceptance criteria:**
  1. Acknowledging sequence S marks all events up to S as acknowledged.
  2. Compaction deletes only acknowledged events.
  3. Compaction never causes a sequence number to be reused (FR-005).
- **Verification:** Integration tests.
- **Dependencies and risks:** ADR-0005. Owner decision D-08 (2026-12-23): keep until every consumer acknowledges.

### FR-018 Retention limits

- **Priority:** P1
- **Status:** approved
- **Description:** Optional limits by age or count for unacknowledged events, with an explicit, documented behaviour when exceeded (report only, by default).
- **Rationale:** Prevents unbounded growth when no consumer runs, without silently dropping data.
- **Acceptance criteria:**
  1. By default, unacknowledged events are never deleted automatically.
  2. When a configured limit is exceeded, `status` and the Dart API report it.
- **Verification:** Integration tests.
- **Dependencies and risks:** Deleting unacknowledged events would be data loss; that option, if ever added, needs owner approval.

### FR-019 In-process change signal

- **Priority:** P1
- **Status:** approved
- **Description:** The adapter exposes a best-effort Dart stream that signals when new events may be available. The change log remains the source of truth.
- **Rationale:** Lets UIs and upload workers react without polling (UC-10).
- **Acceptance criteria:**
  1. After a write through the adapter commits, the stream emits within one event-loop turn.
  2. Documentation states that writes from other connections or processes may not be signalled.
- **Verification:** Adapter tests.
- **Dependencies and risks:** Mechanism differs per wrapper (spec: adapter-contract).

## C. Lifecycle and schema

### FR-020 Idempotent installation

- **Priority:** P0
- **Status:** approved
- **Description:** Installing capture is idempotent and atomic: re-running it never duplicates triggers or metadata, and a failure leaves the previous state intact.
- **Rationale:** Setup must be safe to repeat (charter Section 6, reliability).
- **Acceptance criteria:**
  1. Running install twice yields the same schema as running it once.
  2. An install that fails part-way leaves no partial set of triggers (installation runs in one transaction).
  3. Install records what it installed, with a fingerprint per trigger.
- **Verification:** Integration tests including injected failure.
- **Dependencies and risks:** SQLite DDL is transactional; ADR-0007.

### FR-021 Verification

- **Priority:** P0
- **Status:** approved
- **Description:** The installed state can be verified against the expected state: every monitored table has exactly its expected triggers, with expected definitions.
- **Rationale:** Detects schema drift, manual edits and partial installs (risk R-07).
- **Acceptance criteria:**
  1. Verification reports missing, extra, outdated and foreign triggers separately.
  2. Verification is read-only.
- **Verification:** Integration tests; CLI `doctor` tests.
- **Dependencies and risks:** ADR-0007.

### FR-022 Clean uninstall

- **Priority:** P0
- **Status:** approved
- **Description:** Uninstall removes all product-owned triggers and, on request, the change log and metadata, without touching application objects.
- **Rationale:** Users must be able to leave without residue (UC-09).
- **Acceptance criteria:**
  1. After uninstall, no `_cf_` triggers remain.
  2. Removing the change log requires a separate, explicit option because it deletes data.
- **Verification:** Integration tests.
- **Dependencies and risks:** Spec: schema-and-migrations.

### FR-023 Schema changes

- **Priority:** P0
- **Status:** approved
- **Description:** The product provides a documented way to keep triggers correct across application migrations: drop capture triggers before structural changes to monitored tables and regenerate them afterwards.
- **Rationale:** A trigger blocks `DROP COLUMN` on a column it references (host probe P12), and `RENAME COLUMN` leaves payload keys stale (host probe P13).
- **Acceptance criteria:**
  1. A documented migration helper wraps a migration so that triggers are regenerated in the same transaction.
  2. After any migration, verification (FR-021) detects tables whose triggers no longer match their columns.
- **Verification:** Integration tests covering add, rename and drop column, and new tables.
- **Dependencies and risks:** Spec: schema-and-migrations. Risk R-07.

### FR-024 Suppressing capture of remote changes

- **Priority:** P0
- **Status:** approved
- **Description:** A consumer can apply changes received from elsewhere without them being captured as new local changes.
- **Rationale:** Without this, a sync loop would echo every server change back to the server (UC-03).
- **Acceptance criteria:**
  1. Writes made inside a remote-apply scope produce no events.
  2. The scope is transaction-bound: if the transaction rolls back, the suppression does not persist.
  3. Writes outside the scope are captured as usual, including concurrent writes on other connections.
- **Verification:** Integration tests, including a concurrent-writer test.
- **Dependencies and risks:** Proposed mechanism (a flag row read by trigger WHEN clauses, set and cleared inside the writer's transaction) must be validated in M1 (R-10). Decision request D-07.

### FR-025 Transaction grouping

- **Priority:** P1
- **Status:** approved
- **Description:** Events written by the same transaction can be identified as a group.
- **Rationale:** Lets consumers apply a group atomically on the server.
- **Acceptance criteria:**
  1. Events from one transaction share a group identifier; different transactions have different identifiers.
- **Verification:** Integration tests.
- **Dependencies and risks:** SQLite exposes no transaction identifier to triggers; the mechanism needs M1 research (R-11).

## D. Adapters

### FR-026 sqflite adapter

- **Priority:** P0
- **Status:** approved
- **Description:** An adapter for sqflite installs, verifies and uses capture on a sqflite `Database` without changing how the app writes data.
- **Rationale:** sqflite is the most-used Flutter SQLite package (pub.dev: 5,584 likes and about 4.4 million downloads in 30 days, read 2026-12-17).
- **Acceptance criteria:**
  1. The adapter passes the full conformance suite on Android and iOS (COMP-001, COMP-002).
  2. The app's existing `insert`, `update`, `delete`, `rawQuery`, `execute`, `batch` and `transaction` calls are captured unchanged.
- **Verification:** Conformance suite on emulators and simulators.
- **Dependencies and risks:** Owner decision D-05 (2026-12-23): sqflite is the first adapter.

### FR-027 Adapter conformance suite

- **Priority:** P0
- **Status:** approved
- **Description:** A reusable test suite that every adapter, including third-party adapters, must pass.
- **Rationale:** Makes compatibility claims evidence-based (charter Section 7).
- **Acceptance criteria:**
  1. The suite covers FR-001 to FR-024 behaviours that depend on the wrapper.
  2. The suite runs against `sqflite_common_ffi` in CI without a device.
- **Verification:** Running the suite in CI.
- **Dependencies and risks:** Spec: adapter-contract.

### FR-028 package:sqlite3 and Drift adapters

- **Priority:** P1
- **Status:** approved
- **Description:** Adapters for `package:sqlite3` and Drift (native).
- **Rationale:** These cover the modern, bundled-SQLite part of the ecosystem.
- **Acceptance criteria:**
  1. Each adapter passes the conformance suite on its declared platforms.
- **Verification:** Conformance suite.
- **Dependencies and risks:** Planned for M5.

## E. Command-line tool

### FR-030 Read-only project inspection

- **Priority:** P0
- **Status:** approved
- **Description:** `inspect` analyses `pubspec.yaml`, `pubspec.lock` and Dart sources to detect SQLite packages, versions, database opening code and migrations, without modifying anything.
- **Rationale:** Existing-app adoption starts with understanding the project (UC-04).
- **Acceptance criteria:**
  1. `inspect` never writes files (verified by fixture checksum tests).
  2. Every detection includes its evidence (file and line) and a confidence level.
  3. Unknown or ambiguous findings are reported as such.
- **Verification:** CLI fixture tests.
- **Dependencies and risks:** Static analysis cannot prove runtime behaviour (risk R-12).

### FR-031 Machine-readable output

- **Priority:** P0
- **Status:** approved
- **Description:** Every command supports `--json` with a versioned, documented schema and never prompts when `--json` is set.
- **Rationale:** Coding agents and CI need stable output (P-4).
- **Acceptance criteria:**
  1. JSON output validates against the published schema for its version.
  2. With `--json`, missing answers cause a structured `questions` result, not a prompt.
- **Verification:** Schema validation tests.
- **Dependencies and risks:** ADR-0009.

### FR-032 Integration plan and questions

- **Priority:** P0
- **Status:** approved
- **Description:** `init --dry-run` produces a complete plan of file and database changes and lists only the questions it could not answer, each with an identifier and allowed values.
- **Rationale:** Safe setup and explicit consent (charter principle 7).
- **Acceptance criteria:**
  1. The dry run lists every file and database change that apply would make.
  2. Each question has a stable ID, allowed values and a default only when the default is safe.
- **Verification:** CLI fixture tests.
- **Dependencies and risks:** Spec: cli-and-codebase-inspection.

### FR-033 Safe apply

- **Priority:** P0
- **Status:** approved
- **Description:** `init --apply` performs exactly the dry-run plan, only after all safety-critical questions are answered, backs up files it changes, and refuses to overwrite modified files.
- **Rationale:** Prevents unsafe automatic edits (risk R-08).
- **Acceptance criteria:**
  1. `--yes` does not answer safety-critical questions.
  2. Apply fails without changes if the project changed since the plan was produced.
  3. Every changed file has a backup or a patch the user can revert.
- **Verification:** CLI fixture tests including partial failure.
- **Dependencies and risks:** ADR-0009.

### FR-034 Reviewable configuration file

- **Priority:** P0
- **Status:** approved
- **Description:** Setup writes a configuration file that can be reviewed and committed, describing monitored tables and payload policies.
- **Rationale:** Makes capture settings explicit and versionable.
- **Acceptance criteria:**
  1. The configuration format is documented and validated with clear errors.
- **Verification:** Unit tests on parsing and validation.
- **Dependencies and risks:** Spec: configuration-format.

### FR-035 Diagnostics: doctor and status

- **Priority:** P0
- **Status:** approved
- **Description:** `doctor` verifies configuration, code integration and (when given a database file) installed triggers; `status` reports log size and acknowledgement state.
- **Rationale:** Users must be able to confirm capture is working (UC-06).
- **Acceptance criteria:**
  1. Each finding is labelled detected, inferred, configured or unknown.
  2. `doctor` exits non-zero when a P0 check fails.
- **Verification:** CLI tests with fixture projects and fixture databases.
- **Dependencies and risks:** Spec: observability-and-diagnostics.

### FR-036 Deterministic exit codes

- **Priority:** P0
- **Status:** approved
- **Description:** Commands use a documented, stable set of exit codes.
- **Rationale:** CI and agents branch on exit codes.
- **Acceptance criteria:**
  1. Each documented failure class maps to one exit code, covered by tests.
- **Verification:** CLI tests.
- **Dependencies and risks:** Spec: error-model.

### FR-037 CLI uninstall

- **Priority:** P1
- **Status:** approved
- **Description:** `uninstall` removes integration code and configuration the CLI added, with a dry run.
- **Rationale:** Symmetry with `init`.
- **Acceptance criteria:**
  1. `uninstall --dry-run` lists every change; apply removes only what init added.
- **Verification:** CLI fixture tests.
- **Dependencies and risks:** Depends on FR-033 records of what was added.

## F. New-app API

### FR-040 Optional Dart-first schema and query API

- **Priority:** P2
- **Status:** approved
- **Description:** A separate, optional package for defining schema and queries in Dart, participating in capture automatically.
- **Rationale:** Adoption path 2 in the vision.
- **Acceptance criteria:**
  1. Defined only after the core and one adapter are stable; requirements to be written then.
- **Verification:** To be defined.
- **Dependencies and risks:** ADR-0010. Risk R-13 (scope creep).
