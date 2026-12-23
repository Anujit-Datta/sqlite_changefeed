# Traceability matrix

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17, updated 2026-12-23 |

Links each requirement to the product goal it serves, the specification and ADRs
that describe it, how it will be verified, and the milestone that delivers it.
Goals are defined in [product requirements](../requirements/product-requirements.md).
No requirement is verified yet: M0 contains no product code.

## Goals to requirements

| Goal | Requirements |
|---|---|
| G-01 | FR-001, FR-002, FR-003, FR-004, FR-005, FR-006, FR-007, FR-008, FR-009, FR-010, FR-011, FR-012, FR-013, FR-014, FR-015, FR-026, FR-027, FR-028 |
| G-02 | FR-004, FR-005, FR-024, FR-025, NFR-001, NFR-002, NFR-003, NFR-004 |
| G-03 | FR-006, FR-016, FR-017, FR-018, FR-019 |
| G-04 | FR-020, FR-021, FR-022, FR-023, FR-030, FR-031, FR-032, FR-033, FR-034, FR-035, FR-036, FR-037, NFR-008 |
| G-05 | FR-011, FR-012, FR-013, FR-014, FR-015, NFR-005, NFR-006, NFR-007 ; COMP-001 to COMP-011, SEC-001 to SEC-010 |
| G-06 | FR-040, NFR-009, NFR-010, NFR-011, NFR-012, NFR-013, NFR-014, NFR-015, NFR-016 |

## Functional requirements

| Requirement | Priority | Goal | Specification | ADRs | Verification | Milestone | Status |
|---|---|---|---|---|---|---|---|
| [FR-001](../requirements/functional-requirements.md#fr-001-capture-insert) Capture INSERT | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0005 | Core integration test on every adapter in the conformance suite; host probe P01 (evidence only). | M1 (evidence), M2 | approved |
| [FR-002](../requirements/functional-requirements.md#fr-002-capture-update) Capture UPDATE | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0005 | Core integration tests; host probe P05 (UPSERT). | M1 (evidence), M2 | approved |
| [FR-003](../requirements/functional-requirements.md#fr-003-capture-delete) Capture DELETE | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0005 | Core integration tests; host probe P07. | M1 (evidence), M2 | approved |
| [FR-004](../requirements/functional-requirements.md#fr-004-atomic-coupling-of-writes-and-events) Atomic coupling of writes and events | P0 | G-01, G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0005 | Integration tests for rollback and savepoints; crash simulation test (NFR-003); host probes P02 and P03. | M1 (evidence), M2 | approved |
| [FR-005](../requirements/functional-requirements.md#fr-005-monotonic-never-reused-sequence) Monotonic, never-reused sequence | P0 | G-01, G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0005 | Unit and integration tests; host probe P14 shows plain rowids can be reused while AUTOINCREMENT values are not. | M1 (evidence), M2 | approved |
| [FR-006](../requirements/functional-requirements.md#fr-006-versioned-event-schema) Versioned event schema | P0 | G-01, G-03 | [change-event-model](../specs/change-event-model.md) | ADR-0003, ADR-0005 | Unit tests on serialisation; review of CHANGELOG entries. | M1 (evidence), M2 | approved |
| [FR-007](../requirements/functional-requirements.md#fr-007-primary-key-identification) Primary key identification | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0004 | Unit tests for key encoding; integration tests with composite keys (host probe P06). | M1 (evidence), M2 | approved |
| [FR-008](../requirements/functional-requirements.md#fr-008-tables-without-a-declared-primary-key) Tables without a declared primary key | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0004 | CLI fixture test; core integration test. | M1 (evidence), M2 | approved |
| [FR-009](../requirements/functional-requirements.md#fr-009-without-rowid-tables) WITHOUT ROWID tables | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0004 | Integration test; host probe P06. | M1 (evidence), M2 | approved |
| [FR-010](../requirements/functional-requirements.md#fr-010-objects-that-are-not-captured) Objects that are not captured | P0 | G-01 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002 | CLI and core tests. | M1 (evidence), M2 | approved |
| [FR-011](../requirements/functional-requirements.md#fr-011-payload-policy-per-table) Payload policy per table | P0 | G-01, G-05 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0003, ADR-0012 | Unit tests on SQL generation; integration tests per policy. | M1 (evidence), M2 | approved |
| [FR-012](../requirements/functional-requirements.md#fr-012-blob-and-large-values) BLOB and large values | P0 | G-01, G-05 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0003, ADR-0012 | Integration tests with BLOB and large TEXT values. | M1 (evidence), M2 | approved |
| [FR-013](../requirements/functional-requirements.md#fr-013-replace-conflict-deletions) REPLACE conflict deletions | P0 | G-01, G-05 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0007 | Conformance test; host probe P04 (OFF and ON). | M1 (evidence), M2 | approved |
| [FR-014](../requirements/functional-requirements.md#fr-014-no-op-update-filtering) No-op update filtering | P1 | G-01, G-05 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0007 | Integration tests. | M1 (evidence), M2 | approved |
| [FR-015](../requirements/functional-requirements.md#fr-015-coexistence-with-application-triggers) Coexistence with application triggers | P0 | G-01, G-05 | [sqlite-trigger-design](../specs/sqlite-trigger-design.md), [change-event-model](../specs/change-event-model.md) | ADR-0002, ADR-0007 | Integration tests with pre-existing application triggers. | M1 (evidence), M2 | approved |
| [FR-016](../requirements/functional-requirements.md#fr-016-ordered-paginated-reads) Ordered, paginated reads | P0 | G-03 | [change-event-model](../specs/change-event-model.md), [dart-api-design](../specs/dart-api-design.md) | ADR-0005 | Unit and integration tests. | M1 (evidence), M2 | approved |
| [FR-017](../requirements/functional-requirements.md#fr-017-acknowledgement-and-compaction) Acknowledgement and compaction | P0 | G-03 | [change-event-model](../specs/change-event-model.md), [dart-api-design](../specs/dart-api-design.md) | ADR-0005 | Integration tests. | M1 (evidence), M2 | approved |
| [FR-018](../requirements/functional-requirements.md#fr-018-retention-limits) Retention limits | P1 | G-03 | [change-event-model](../specs/change-event-model.md), [dart-api-design](../specs/dart-api-design.md) | ADR-0005 | Integration tests. | M1 (evidence), M2 | approved |
| [FR-019](../requirements/functional-requirements.md#fr-019-in-process-change-signal) In-process change signal | P1 | G-03 | [change-event-model](../specs/change-event-model.md), [dart-api-design](../specs/dart-api-design.md) | ADR-0005 | Adapter tests. | M1 (evidence), M2 | approved |
| [FR-020](../requirements/functional-requirements.md#fr-020-idempotent-installation) Idempotent installation | P0 | G-04 | [schema-and-migrations](../specs/schema-and-migrations.md), [sqlite-trigger-design](../specs/sqlite-trigger-design.md) | ADR-0007 | Integration tests including injected failure. | M1 (evidence), M2 | approved |
| [FR-021](../requirements/functional-requirements.md#fr-021-verification) Verification | P0 | G-04 | [schema-and-migrations](../specs/schema-and-migrations.md), [sqlite-trigger-design](../specs/sqlite-trigger-design.md) | ADR-0007 | Integration tests; CLI `doctor` tests. | M1 (evidence), M2 | approved |
| [FR-022](../requirements/functional-requirements.md#fr-022-clean-uninstall) Clean uninstall | P0 | G-04 | [schema-and-migrations](../specs/schema-and-migrations.md), [sqlite-trigger-design](../specs/sqlite-trigger-design.md) | ADR-0007 | Integration tests. | M1 (evidence), M2 | approved |
| [FR-023](../requirements/functional-requirements.md#fr-023-schema-changes) Schema changes | P0 | G-04 | [schema-and-migrations](../specs/schema-and-migrations.md), [sqlite-trigger-design](../specs/sqlite-trigger-design.md) | ADR-0007 | Integration tests covering add, rename and drop column, and new tables. | M1 (evidence), M2 | approved |
| [FR-024](../requirements/functional-requirements.md#fr-024-suppressing-capture-of-remote-changes) Suppressing capture of remote changes | P0 | G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md), [sqlite-trigger-design](../specs/sqlite-trigger-design.md) | ADR-0008, ADR-0006 | Integration tests, including a concurrent-writer test. | M1 (evidence), M2 | approved |
| [FR-025](../requirements/functional-requirements.md#fr-025-transaction-grouping) Transaction grouping | P1 | G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md), [sqlite-trigger-design](../specs/sqlite-trigger-design.md) | ADR-0008, ADR-0006 | Integration tests. | M1 (evidence), M2 | approved |
| [FR-026](../requirements/functional-requirements.md#fr-026-sqflite-adapter) sqflite adapter | P0 | G-01 | [adapter-contract](../specs/adapter-contract.md) | ADR-0006, ADR-0001 | Conformance suite on emulators and simulators. | M3 | approved |
| [FR-027](../requirements/functional-requirements.md#fr-027-adapter-conformance-suite) Adapter conformance suite | P0 | G-01 | [adapter-contract](../specs/adapter-contract.md) | ADR-0006, ADR-0001 | Running the suite in CI. | M3 | approved |
| [FR-028](../requirements/functional-requirements.md#fr-028-packagesqlite3-and-drift-adapters) package:sqlite3 and Drift adapters | P1 | G-01 | [adapter-contract](../specs/adapter-contract.md) | ADR-0006, ADR-0001 | Conformance suite. | M5 | approved |
| [FR-030](../requirements/functional-requirements.md#fr-030-read-only-project-inspection) Read-only project inspection | P0 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI fixture tests. | M4 | approved |
| [FR-031](../requirements/functional-requirements.md#fr-031-machine-readable-output) Machine-readable output | P0 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | Schema validation tests. | M4 | approved |
| [FR-032](../requirements/functional-requirements.md#fr-032-integration-plan-and-questions) Integration plan and questions | P0 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI fixture tests. | M4 | approved |
| [FR-033](../requirements/functional-requirements.md#fr-033-safe-apply) Safe apply | P0 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI fixture tests including partial failure. | M4 | approved |
| [FR-034](../requirements/functional-requirements.md#fr-034-reviewable-configuration-file) Reviewable configuration file | P0 | G-04 | [configuration-format](../specs/configuration-format.md) | ADR-0009 | Unit tests on parsing and validation. | M4 | approved |
| [FR-035](../requirements/functional-requirements.md#fr-035-diagnostics-doctor-and-status) Diagnostics: doctor and status | P0 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI tests with fixture projects and fixture databases. | M4 | approved |
| [FR-036](../requirements/functional-requirements.md#fr-036-deterministic-exit-codes) Deterministic exit codes | P0 | G-04 | [error-model](../specs/error-model.md), [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI tests. | M4 | approved |
| [FR-037](../requirements/functional-requirements.md#fr-037-cli-uninstall) CLI uninstall | P1 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI fixture tests. | M4 | approved |
| [FR-040](../requirements/functional-requirements.md#fr-040-optional-dart-first-schema-and-query-api) Optional Dart-first schema and query API | P2 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0010 | To be defined. | M6 | approved |

## Non-functional requirements

| Requirement | Priority | Goal | Specification | ADRs | Verification | Milestone | Status |
|---|---|---|---|---|---|---|---|
| [NFR-001](../requirements/non-functional-requirements.md#nfr-001-no-committed-write-without-its-event) No committed write without its event | P0 | G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md) | ADR-0002, ADR-0006 | Conformance suite; compatibility results. | M1, M2 | approved |
| [NFR-002](../requirements/non-functional-requirements.md#nfr-002-no-event-without-a-committed-write) No event without a committed write | P0 | G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md) | ADR-0002, ADR-0006 | Conformance suite. | M1, M2 | approved |
| [NFR-003](../requirements/non-functional-requirements.md#nfr-003-crash-consistency) Crash consistency | P0 | G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md) | ADR-0002, ADR-0006 | Crash simulation test. | M1, M2 | approved |
| [NFR-004](../requirements/non-functional-requirements.md#nfr-004-recoverable-partial-setup) Recoverable partial setup | P0 | G-02 | [transaction-and-concurrency](../specs/transaction-and-concurrency.md) | ADR-0002, ADR-0006 | Integration tests with injected failures. | M1, M2 | approved |
| [NFR-005](../requirements/non-functional-requirements.md#nfr-005-measured-write-overhead) Measured write overhead | P0 | G-05 | [performance-and-benchmarks](../specs/performance-and-benchmarks.md) | ADR-0002, ADR-0003, ADR-0011 | Benchmark suite. | M1, M2 | approved |
| [NFR-006](../requirements/non-functional-requirements.md#nfr-006-bounded-log-growth) Bounded log growth | P0 | G-05 | [performance-and-benchmarks](../specs/performance-and-benchmarks.md) | ADR-0002, ADR-0003, ADR-0011 | Benchmark and integration test. | M1, M2 | approved |
| [NFR-007](../requirements/non-functional-requirements.md#nfr-007-no-per-write-dart-work) No per-write Dart work | P0 | G-05 | [performance-and-benchmarks](../specs/performance-and-benchmarks.md) | ADR-0002, ADR-0003, ADR-0011 | Design review; integration test P08 equivalent on each adapter. | M1, M2 | approved |
| [NFR-008](../requirements/non-functional-requirements.md#nfr-008-safe-by-default) Safe by default | P0 | G-04 | [cli-and-codebase-inspection](../specs/cli-and-codebase-inspection.md) | ADR-0009 | CLI tests. | M4 | approved |
| [NFR-009](../requirements/non-functional-requirements.md#nfr-009-documented-public-api) Documented public API | P0 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | CI. | M2 to M7 | approved |
| [NFR-010](../requirements/non-functional-requirements.md#nfr-010-formatting-and-static-analysis) Formatting and static analysis | P0 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | CI. | M2 to M7 | approved |
| [NFR-011](../requirements/non-functional-requirements.md#nfr-011-test-coverage) Test coverage | P0 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | CI coverage job; traceability review. | M2 to M7 | approved |
| [NFR-012](../requirements/non-functional-requirements.md#nfr-012-supported-sdk-floor) Supported SDK floor | P0 | G-06 | [platform-support](../specs/platform-support.md) | ADR-0001 | CI matrix. | M2 to M7 | approved |
| [NFR-013](../requirements/non-functional-requirements.md#nfr-013-minimal-dependencies) Minimal dependencies | P0 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | Review; pubspec check in CI. | M2 to M7 | approved |
| [NFR-014](../requirements/non-functional-requirements.md#nfr-014-semantic-versioning) Semantic versioning | P0 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | Release review. | M2 to M7 | approved |
| [NFR-015](../requirements/non-functional-requirements.md#nfr-015-executable-examples) Executable examples | P0 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | CI. | M2 to M7 | approved |
| [NFR-016](../requirements/non-functional-requirements.md#nfr-016-pubdev-quality) pub.dev quality | P1 | G-06 | [dart-api-design](../specs/dart-api-design.md) | ADR-0001 | `pana` in CI. | M2 to M7 | approved |

## Compatibility and security requirements

Compatibility requirements (COMP-001 to COMP-011) are traced in the
[compatibility matrix](../requirements/compatibility-matrix.md), which gives the
verification method for each row. Platform evidence is planned in
[milestone M1](../plans/milestone-m1.md). Security requirements (SEC-001 to
SEC-010) are traced in [security and privacy](../requirements/security-and-privacy.md).

## Risks

Each risk in the [risk register](risk-register.md) names the requirements it threatens.
