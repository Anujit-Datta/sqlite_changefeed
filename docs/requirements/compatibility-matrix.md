# Compatibility matrix

| | |
|---|---|
| **Status** | Targets approved (2026-12-23, decision D-13). **Nothing in this matrix is verified yet.** |
| **Date** | 2026-12-17 |

The charter requires a narrow, honest support matrix: a combination is
"supported" only when its tests pass, never because a dependency was
detected. Today every row below is a **target**; the "Evidence" column says
what must exist before the row can change to *supported*.

## 1. Target combinations

| ID | Integration | Priority | Target status | Evidence required | Current evidence |
|---|---|---|---|---|---|
| COMP-001 | sqflite on Android (system SQLite) | P0 | Supported at first release | Conformance suite on emulators covering the oldest and newest Android API in scope | None |
| COMP-002 | sqflite on iOS (system SQLite) | P0 | Supported at first release | Conformance suite on a simulator for the oldest and newest iOS in scope | None |
| COMP-003 | sqflite on macOS | P1 | Supported later | Conformance suite on macOS | None |
| COMP-004 | `sqflite_common_ffi` on Linux, macOS, Windows | P0 | Supported for tests and desktop | Conformance suite in CI on Linux | None |
| COMP-005 | `package:sqlite3` (bundled SQLite via build hooks) | P1 | Supported in M5 | Native conformance suite; FFI tests | None |
| COMP-006 | Drift on `NativeDatabase` | P1 | Supported in M5 | Executor/connection integration tests | None |
| COMP-007 | Drift on sqflite | Later | Not planned before 1.0 | Dedicated adapter tests | None |
| COMP-008 | SQLCipher (`sqflite_sqlcipher`, or `package:sqlite3` with SQLCipher) | Deferred | Not planned before 1.0 | Encryption and trigger tests | None |
| COMP-009 | Flutter web | Deferred | Not planned | Separate platform design | None |
| COMP-010 | Minimum SQLite feature floor | P0 | See section 3 | Runtime feature detection tests on oldest supported Android | Host probe only |
| COMP-011 | Custom wrappers via the public adapter contract | P1 | Supported when the conformance suite passes | Third-party conformance run | None |

Each supported row must eventually record: package and version, Flutter and
Dart version, OS and architecture, SQLite version, journal mode, connection
model, tested operations, known limitations and the CI job or reproducible
manual evidence.

## 2. Platform SQLite versions

sqflite on Android uses the operating system's SQLite ("The SQLite version is
the one of the device", `sqflite_android` documentation). Flutter 3.50
supports Android API 24 to 37 (Flutter "Supported deployment platforms").
Android's own documentation lists these versions and warns that "some device
manufacturers include different versions of SQLite on their devices":

| Android API | SQLite (per Android docs) |
|---|---|
| 24 | 3.9 |
| 26 | 3.18 |
| 27 | 3.19 |
| 28 | 3.22 |
| 30 | 3.28 |
| 31 to 33 | 3.32 |
| 34 | 3.39, later 3.42 (upgraded within the API level) |
| 35 | 3.44 |
| 36.1, 37 | 3.50 |

API levels not listed use the version of the next-lower listed release.

**iOS:** the system SQLite version per iOS release has not been confirmed from
an Apple source. It must be measured on simulators in M1 (open question Q-03).

`package:sqlite3` 3.x bundles its own SQLite through build hooks, so its
SQLite version is controlled by the package, not the device.

## 3. SQLite features the design may rely on

Because Android API 24 ships SQLite 3.9, generated SQL must not depend on
newer features unless the adapter detects them at runtime.

| Feature | First SQLite version | Source | Design rule |
|---|---|---|---|
| Row triggers, `WHEN`, `RAISE` | Long-standing | sqlite.org, CREATE TRIGGER | Required; available on all targets |
| `AUTOINCREMENT` | Long-standing | sqlite.org, AUTOINCREMENT | Required (FR-005) |
| JSON functions | Built in by default from **3.38.0**; earlier only if compiled with JSON1 | sqlite.org, JSON functions; release notes | **Unverified on Android API 24 to 33.** See ADR-0012 and Q-01. |
| `RETURNING` | 3.35.0 | sqlite.org release notes | Not used in generated SQL |
| `ALTER TABLE DROP COLUMN` | 3.35.0 | sqlite.org release notes | Not used by the product; migrations helper must not assume it |
| `STRICT` tables | 3.37.0 | sqlite.org release notes | Not used for product tables |
| UPSERT | 3.24.0 (SQLite release history; not re-verified in this PR) | — | Not used in generated SQL; app UPSERTs are captured where available |
| `ALTER TABLE RENAME COLUMN` | 3.25.0 (release history; not re-verified) | — | Must be handled by migration guidance where the app uses it |
| `sqlite_schema` name | 3.33.0 (release history; not re-verified) | — | Use `sqlite_master`, which works on all versions |

## 4. Open compatibility questions

| ID | Question | How it will be answered |
|---|---|---|
| Q-01 | Are JSON functions available in the system SQLite of Android API 24 to 33 emulator images? | M1 probe: `SELECT json_object('a', 1)` on each emulator image |
| Q-02 | Can the sqflite adapter set `PRAGMA recursive_triggers = ON` reliably for every connection sqflite opens? | M1 adapter experiment; sqflite source review |
| Q-03 | Which SQLite version does each supported iOS version ship? | M1 simulator probe with `sqlite_version()` |
| Q-04 | Do OEM Android builds differ in ways that affect triggers? | Best effort: run probes on available physical devices; document as a residual risk |
