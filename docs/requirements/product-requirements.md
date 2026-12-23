# Product requirements

| | |
|---|---|
| **Status** | Baseline approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

This document states the product goals, the scope of the first release, and
how detailed requirements are organised. The owner approved the
baseline on 2026-12-23 (decision D-13), so every requirement in this folder is
`approved`. None is implemented or verified yet.

## 1. Product goals

| ID | Goal | Measured by |
|---|---|---|
| G-01 | An existing sqflite app can capture committed row changes on chosen tables without changing its write code. | FR-001 to FR-010, COMP-001, COMP-002, end-to-end example test |
| G-02 | Captured changes are transactionally correct under documented conditions. | FR-004, FR-005, NFR-001 to NFR-004 |
| G-03 | Consumers can read, acknowledge and compact changes with a stable, versioned event format. | FR-006, FR-016 to FR-018 |
| G-04 | Setup is safe, reviewable and repeatable, for humans and coding agents. | FR-020 to FR-023, FR-030 to FR-037, NFR-008 |
| G-05 | Limits, compatibility, performance and privacy are documented with evidence. | COMP-*, SEC-*, NFR-005 to NFR-007 |
| G-06 | The project is maintainable and credible as public open source. | NFR-009 to NFR-016 |

## 2. Scope of the first public release (proposed)

**In scope (P0)**

- Core package `sqlite_changefeed`: event model, change-log schema, trigger
  generation, install/verify/uninstall, read/acknowledge/compact API.
- Adapter `sqlite_changefeed_sqflite` for sqflite on Android and iOS, plus
  `sqflite_common_ffi` for desktop tests.
- CLI `sqlite_changefeed_cli`: `inspect`, `init` (dry-run and apply),
  `doctor`, `status`, `uninstall`, with JSON output.
- One example app and an adapter conformance suite.

**Next (P1):** `package:sqlite3` adapter, Drift adapter, transaction grouping
of events, configurable retention by age.

**Later (P2):** optional Dart-first schema and query package.

**Deferred:** Flutter web, SQLCipher-specific validation, Floor, any sync
transport or conflict resolution.

## 3. Requirement documents

| Document | Prefix | Contents |
|---|---|---|
| [Functional requirements](functional-requirements.md) | `FR-` | Capture, consumption, lifecycle, adapters, CLI, new-app API |
| [Non-functional requirements](non-functional-requirements.md) | `NFR-` | Reliability, performance, maintainability, quality gates |
| [Compatibility matrix](compatibility-matrix.md) | `COMP-` | Wrapper, platform and SQLite-version support with evidence status |
| [Security and privacy](security-and-privacy.md) | `SEC-` | Data handling, threat model, privacy defaults |
| [Glossary](glossary.md) | — | Terms used across documents |

Traceability from goals to requirements, specifications, tests and milestones
is in [`docs/project/traceability-matrix.md`](../project/traceability-matrix.md).

## 4. Requirement format and lifecycle

Each requirement has: ID and title, description, priority (P0, P1, P2 or
deferred), rationale, acceptance criteria, verification method, dependencies
and risks, and status.

Status values follow the charter: `proposed`, `approved`, `implemented`,
`verified`, `deferred`, `rejected`. A requirement becomes `verified` only when
its stated verification method has passed. The agent never marks a
requirement `approved` on its own: only the repository owner approves, and the
approval is recorded in the [decision log](../project/decision-log.md).

## 5. Constraints that shape every requirement

1. **Old SQLite on Android.** sqflite on Android uses the device's SQLite
   ("The SQLite version is the one of the device", `sqflite_android`
   documentation). Flutter supports Android API 24 to 37, and Android's
   documentation lists SQLite 3.9 for API 24 and 3.32 for API 31 to 33.
   Generated SQL must therefore avoid newer features unless their presence is
   detected at runtime (COMP-010).
2. **Triggers are row-level only.** SQLite supports only `FOR EACH ROW`
   triggers (sqlite.org, CREATE TRIGGER).
3. **No transport.** The product never sends data over a network (SEC-001).
