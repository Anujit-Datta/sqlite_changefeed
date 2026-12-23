# Non-functional requirements

| | |
|---|---|
| **Status** | All requirements `approved` (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

The charter (Section 6) requires measurable targets to be agreed with the owner before they become release gates. Targets below are proposals unless stated otherwise.

## Summary

| ID | Title | Priority | Status |
|---|---|---|---|
| [NFR-001](#nfr-001-no-committed-write-without-its-event) | No committed write without its event | P0 | approved |
| [NFR-002](#nfr-002-no-event-without-a-committed-write) | No event without a committed write | P0 | approved |
| [NFR-003](#nfr-003-crash-consistency) | Crash consistency | P0 | approved |
| [NFR-004](#nfr-004-recoverable-partial-setup) | Recoverable partial setup | P0 | approved |
| [NFR-005](#nfr-005-measured-write-overhead) | Measured write overhead | P0 | approved |
| [NFR-006](#nfr-006-bounded-log-growth) | Bounded log growth | P0 | approved |
| [NFR-007](#nfr-007-no-per-write-dart-work) | No per-write Dart work | P0 | approved |
| [NFR-008](#nfr-008-safe-by-default) | Safe by default | P0 | approved |
| [NFR-009](#nfr-009-documented-public-api) | Documented public API | P0 | approved |
| [NFR-010](#nfr-010-formatting-and-static-analysis) | Formatting and static analysis | P0 | approved |
| [NFR-011](#nfr-011-test-coverage) | Test coverage | P0 | approved |
| [NFR-012](#nfr-012-supported-sdk-floor) | Supported SDK floor | P0 | approved |
| [NFR-013](#nfr-013-minimal-dependencies) | Minimal dependencies | P0 | approved |
| [NFR-014](#nfr-014-semantic-versioning) | Semantic versioning | P0 | approved |
| [NFR-015](#nfr-015-executable-examples) | Executable examples | P0 | approved |
| [NFR-016](#nfr-016-pubdev-quality) | pub.dev quality | P1 | approved |

## A. Reliability

### NFR-001 No committed write without its event

- **Priority:** P0
- **Status:** approved
- **Description:** Under every documented support condition, a committed write to a monitored table always has its event.
- **Rationale:** Core trust property (G-02).
- **Acceptance criteria:**
  1. Conformance suite passes on every supported combination.
  2. Known exceptions (for example FR-013 with recursive triggers off) are listed in the compatibility matrix.
- **Verification:** Conformance suite; compatibility results.
- **Dependencies and risks:** Risk R-01.

### NFR-002 No event without a committed write

- **Priority:** P0
- **Status:** approved
- **Description:** Rolled-back writes never leave events.
- **Rationale:** Phantom events would corrupt downstream systems.
- **Acceptance criteria:**
  1. Rollback and savepoint tests pass on every adapter.
- **Verification:** Conformance suite.
- **Dependencies and risks:** None.

### NFR-003 Crash consistency

- **Priority:** P0
- **Status:** approved
- **Description:** After a process kill at any point, reopening the database shows rows and events consistent with each other.
- **Rationale:** Mobile apps are killed by the OS routinely.
- **Acceptance criteria:**
  1. A crash-injection test (kill during write transactions, reopen, compare) passes 1,000 iterations without inconsistency on desktop, and a reduced run on one Android emulator.
- **Verification:** Crash simulation test.
- **Dependencies and risks:** Relies on SQLite's atomic commit; test validates the integration, not SQLite.

### NFR-004 Recoverable partial setup

- **Priority:** P0
- **Status:** approved
- **Description:** Any interrupted install, upgrade or uninstall is detectable and recoverable by re-running the command.
- **Rationale:** Charter Section 6, reliability.
- **Acceptance criteria:**
  1. Fault-injection tests at each step leave a state that `doctor` reports and a re-run repairs.
- **Verification:** Integration tests with injected failures.
- **Dependencies and risks:** ADR-0007.

## B. Performance

### NFR-005 Measured write overhead

- **Priority:** P0
- **Status:** approved
- **Description:** Write overhead of capture is measured against a capture-disabled baseline and published with methodology. Numeric release gates are agreed with the owner after M1 measurements.
- **Rationale:** The charter forbids invented performance claims. The host probe shows overhead is material (about 4x for full-snapshot bulk inserts, indicative only).
- **Acceptance criteria:**
  1. A reproducible benchmark suite covers single-row and bulk INSERT, UPDATE and DELETE, small and large rows, WAL and rollback journal, for each payload policy.
  2. Results for at least one Android device or emulator and one desktop are published in `docs/testing/benchmark-results.md`.
  3. Release gates are recorded here after the M1 measurements (owner decision D-09, 2026-12-23).
- **Verification:** Benchmark suite.
- **Dependencies and risks:** Spec: performance-and-benchmarks.

### NFR-006 Bounded log growth

- **Priority:** P0
- **Status:** approved
- **Description:** Log growth per event is measured per payload policy, and compaction keeps the log bounded when consumers acknowledge.
- **Rationale:** Storage is limited on mobile devices.
- **Acceptance criteria:**
  1. Benchmark reports bytes per event per policy.
  2. After acknowledging all events and compacting, log row count is zero.
- **Verification:** Benchmark and integration test.
- **Dependencies and risks:** FR-017.

### NFR-007 No per-write Dart work

- **Priority:** P0
- **Status:** approved
- **Description:** Capture itself performs no Dart code per write; all per-row work happens inside SQLite.
- **Rationale:** Keeps overhead predictable and captures writes the Dart layer never sees.
- **Acceptance criteria:**
  1. Code review and design: triggers write the log directly.
- **Verification:** Design review; integration test P08 equivalent on each adapter.
- **Dependencies and risks:** ADR-0002.

## C. Safety of tooling

### NFR-008 Safe by default

- **Priority:** P0
- **Status:** approved
- **Description:** No command modifies files or databases without an explicit apply step; inspection is read-only.
- **Rationale:** Charter principle 7.
- **Acceptance criteria:**
  1. Fixture tests checksum the project before and after every read-only command.
- **Verification:** CLI tests.
- **Dependencies and risks:** FR-030 to FR-033.

## D. Maintainability and quality

### NFR-009 Documented public API

- **Priority:** P0
- **Status:** approved
- **Description:** Every public library member has dartdoc; each package has a README with a runnable example.
- **Rationale:** Portfolio-grade, adoptable library; pub.dev scoring rewards documentation.
- **Acceptance criteria:**
  1. `dart doc` produces no warnings for missing public documentation (enforced with the `public_member_api_docs` lint).
- **Verification:** CI.
- **Dependencies and risks:** None.

### NFR-010 Formatting and static analysis

- **Priority:** P0
- **Status:** approved
- **Description:** Code is formatted with `dart format` and passes `dart analyze` (and `flutter analyze` for Flutter packages) with the project lint set and zero warnings.
- **Rationale:** Charter Section 8 quality gates.
- **Acceptance criteria:**
  1. CI fails on formatting changes or analyzer findings.
- **Verification:** CI.
- **Dependencies and risks:** Lint set proposed in CONTRIBUTING.md.

### NFR-011 Test coverage

- **Priority:** P0
- **Status:** approved
- **Description:** Line coverage of the core package is at least 90%, and every P0 requirement has at least one automated test.
- **Rationale:** Coverage alone is not quality, but a low floor signals gaps.
- **Acceptance criteria:**
  1. Coverage report published from CI.
  2. Traceability matrix shows a test for every P0 requirement.
- **Verification:** CI coverage job; traceability review.
- **Dependencies and risks:** Target is a proposal.

### NFR-012 Supported SDK floor

- **Priority:** P0
- **Status:** approved
- **Description:** The core package supports Dart `>=3.10.0`; each adapter supports at least the SDK floor of the wrapper it adapts (sqflite 2.4.7 requires Dart `^3.12.0` and Flutter `>=3.44.0`).
- **Rationale:** Matches the floor of `sqlite3` and `drift` (Dart `>=3.10.0`), so the core does not exclude their users.
- **Acceptance criteria:**
  1. CI runs on the declared minimum SDK and on current stable.
- **Verification:** CI matrix.
- **Dependencies and risks:** Owner decision D-10 (2026-12-23): core and CLI Dart `>=3.10.0`; the sqflite adapter follows sqflite.

### NFR-013 Minimal dependencies

- **Priority:** P0
- **Status:** approved
- **Description:** The core package depends only on Dart SDK libraries and well-maintained packages from the Dart team where needed; it has no Flutter dependency.
- **Rationale:** Smaller attack surface and fewer conflicts; the core must be usable from pure Dart and from the CLI.
- **Acceptance criteria:**
  1. The core `pubspec.yaml` has no dependency on `flutter`.
  2. Every new dependency is justified in the PR that adds it.
- **Verification:** Review; pubspec check in CI.
- **Dependencies and risks:** Charter Section 3.1.

### NFR-014 Semantic versioning

- **Priority:** P0
- **Status:** approved
- **Description:** Packages follow semantic versioning, and every breaking change is documented with a migration note.
- **Rationale:** Consumers need predictable upgrades.
- **Acceptance criteria:**
  1. CHANGELOG entries for every release; breaking changes listed first.
- **Verification:** Release review.
- **Dependencies and risks:** Spec: operations (later).

### NFR-015 Executable examples

- **Priority:** P0
- **Status:** approved
- **Description:** Example apps and code samples in READMEs are analysed and, where possible, run in CI.
- **Rationale:** Stale examples damage trust.
- **Acceptance criteria:**
  1. CI analyses every example; the sqflite example's integration test runs on at least one emulator job.
- **Verification:** CI.
- **Dependencies and risks:** Mobile CI cost (R-15).

### NFR-016 pub.dev quality

- **Priority:** P1
- **Status:** approved
- **Description:** Published packages reach full pub.dev points at release time.
- **Rationale:** Public credibility (G-06).
- **Acceptance criteria:**
  1. `pana` reports maximum points before each release.
- **Verification:** `pana` in CI.
- **Dependencies and risks:** None.
