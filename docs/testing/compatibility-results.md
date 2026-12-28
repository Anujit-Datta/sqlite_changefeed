# Compatibility results (M1)

| | |
|---|---|
| **Status** | Evidence for review. The design consequences in section 7 were accepted by the owner on 2026-12-28 (decision D-14). |
| **Date** | 2026-12-24 |
| **Plan** | [Milestone M1](../plans/milestone-m1.md), experiments E1 to E3 |
| **Raw results** | [`experiments/m1-device-probe/results/e1-e3/`](../../experiments/m1-device-probe/results/e1-e3/) (runs, jobs and SHA-256 in [`PROVENANCE.md`](../../experiments/m1-device-probe/results/e1-e3/PROVENANCE.md)) |
| **Harness** | [`experiments/m1-device-probe`](../../experiments/m1-device-probe/) |

This document answers the compatibility questions Q-01, Q-02 and Q-03 from
the [compatibility matrix](../requirements/compatibility-matrix.md) and
records how trigger capture behaves on the SQLite builds that `sqflite`
reaches on Android and iOS. Every statement below cites a probe ID; the
probe's code is in the harness and its raw output is in the result file for
each environment.

## 1. Environments

All runs used Flutter 3.50.4 (Dart 3.14.4), `sqflite` 2.4.8 and
`sqflite_common_ffi` 2.4.8, in GitHub Actions.

| Environment | Image or runtime | SQLite (`sqlite_version()`) | Adapter |
|---|---|---|---|
| `android-api24` | Android 7.0, `google_apis` x86_64 emulator | 3.9.2 | sqflite |
| `android-api28` | Android 9, `google_apis` x86_64 emulator | 3.22.0 | sqflite |
| `android-api30` | Android 11, `google_apis` x86_64 emulator | 3.28.0 | sqflite |
| `android-api33` | Android 13, `google_apis` x86_64 emulator | 3.32.2 | sqflite |
| `android-api34` | Android 14, `google_apis` x86_64 emulator | 3.39.2 | sqflite |
| `android-api35` | Android 15, `google_apis` x86_64 emulator | 3.44.3 | sqflite |
| `android-api36` | Android 16, `google_apis` x86_64 emulator | 3.44.3 | sqflite |
| `ios-oldest-*` | Oldest iOS simulator runtime on the `macos-15` image (Apple silicon) | see section 3 | sqflite |
| `ios-newest-*` | Newest iOS simulator runtime on the `macos-latest` image (Apple silicon) | see section 3 | sqflite |
| `linux-ffi` | Ubuntu 24.04 x86_64 host | 3.55.0 (bundled by `package:sqlite3`) | sqflite_common_ffi |

The Android versions match the Android documentation for API 24 to 35.
API 36 reports 3.44.3; the documentation's 3.50 applies to Android 16 QPR2
(API 36.1) and later, which this matrix does not include.

## 2. Q-01: JSON functions on Android

**Answer: not available on Android API 24 to 33.** `json_object`,
`json_array` and `json_valid` fail with `no such function` and
`PRAGMA function_list` lists no JSON function on API 24, 28, 30 and 33
(F02 to F04, F16). They are available on API 34, 35 and 36, on iOS and on
the Linux host. The `->>` operator follows the same split (F05).

Related finding (F17): a trigger that calls a function the SQLite build
lacks is **created without error**; the failure appears later, as an error
on the application's own `INSERT`, which is then rolled back. A capture
trigger that used JSON on API 24 to 33 would therefore break the app's
writes, not just capture.

## 3. Q-03: SQLite on iOS

| Runtime | Image | SQLite |
|---|---|---|
| iOS 18.5 (oldest installed) | `macos-15`, Xcode 16.4 | 3.43.2 |
| iOS 26.5 (newest installed) | `macos-latest`, Xcode 26 | 3.51.0 |

Flutter 3.50 supports iOS 15.0 and later, but the oldest simulator runtime
on GitHub's images is 18.5 (the runtimes each image offers are recorded in
the `*.runtimes.json` files). During M1 a third iOS job tried to download
the iOS 15.5 runtime with `xcodebuild -downloadPlatform`; that download
failed in every run (`Unable to connect to simulator`, exit code 70). The
owner decided (D-15, 2026-12-28) to state iOS 18.5 and later as measured,
keep iOS 15.0 to 18.4 as an open gap, and remove that job.

## 4. SQLite features (E1, E2)

✓ available, ✗ not available (error recorded in the raw results).

| Probe | Feature | API 24 | 28 | 30 | 33 | 34 | 35 | 36 | iOS | Linux |
|---|---|---|---|---|---|---|---|---|---|---|
| F02 to F04, F16 | JSON functions | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F05 | `->>` operator | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F06 | `printf()` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F07 | `iif()` | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F08 | `unixepoch()` | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F09 | Window functions | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F10 | `quote()`, `hex()`, `typeof()` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F11, P05 | UPSERT | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F12 | `RETURNING` | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F13, P13 | `RENAME COLUMN` | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F14 | `DROP COLUMN` | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |
| F15 | `STRICT` tables | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |

Everything the [trigger design](../specs/sqlite-trigger-design.md) relies on
(row triggers, `WHEN`, `AUTOINCREMENT`, `quote()`, `hex()`, `typeof()`,
`printf()`) is available on every environment, including SQLite 3.9.2.

## 5. Trigger behaviour (E1, E2)

The M0 host probes were ported to Dart and run through `sqflite` on every
environment. Results agree with the M0 host results everywhere, except
where a feature is missing (section 4) and for P12.

| Probe | Behaviour | Result |
|---|---|---|
| P01 | AFTER INSERT, UPDATE, DELETE triggers capture each change | Same on all environments: `I, U, D` |
| P02 | Rolled-back transaction leaves no row and no event | Same on all |
| P03 | `ROLLBACK TO` removes only that savepoint's events | Same on all |
| P04 | `INSERT OR REPLACE` emits the delete only with `recursive_triggers = ON` | Same on all |
| P05 | UPSERT captured as `I` then `U` | Same where UPSERT exists (API 30 and later, iOS, Linux) |
| P06 | `WITHOUT ROWID` table with a composite key is captured | Same on all |
| P07 | `DELETE` without `WHERE` emits one event per row | Same on all: 5 of 5 |
| P08 | A write on a second connection is captured | Same on all |
| P09 | A TEMP trigger fires only for its own connection | Same on all |
| P10 | `json_object()` rejects a BLOB; `hex()` works | Same where JSON exists |
| P11 | A no-op UPDATE fires unless a `WHEN` clause filters it | Same on all |
| P12 | `DROP COLUMN` of a column a capture trigger uses | **Differs**, see below |
| P13 | `RENAME COLUMN` rewrites trigger bodies | Same where the feature exists |
| P14 | `AUTOINCREMENT` avoids sequence reuse after deleting the newest rows | Same on all |
| P16 | `quote()` keeps storage classes distinct | Text forms identical; on API 24 to 33 `quote(1)` returns the integer `1`, not the text `'1'` |

**P12, `DROP COLUMN` with a capture trigger.** On the Linux host (as in M0)
the `ALTER TABLE ... DROP COLUMN` fails because the trigger refers to the
column. On Android API 34, 35, 36 and on iOS the same statement
**succeeds**, and the application's next `INSERT` into the table then
**fails** with `no such column: NEW.qty`. The probe also reads
`PRAGMA legacy_alter_table`: it is `1` by default on Android API 30 and
later and on both iOS runtimes, and `0` on the Linux host (API 24 and 28 do
not report it). With the legacy setting, SQLite does not check trigger
bodies during `ALTER TABLE`. A migration that drops a monitored column on a phone would
therefore break the app's writes to that table until the triggers are
regenerated.

## 6. Q-02: connection model and `recursive_triggers` (E3)

**Answer: yes for the connection sqflite gives the adapter, no for any
other.** `recursive_triggers` is a per-connection setting in every
environment.

| Probe | Question | Result on every environment |
|---|---|---|
| C01 | Does the setting survive ordinary calls, a transaction, a batch and 50 queries on one `Database`? | Yes; the REPLACE delete is captured |
| C02 | Do 20 concurrent queries all see it, in rollback-journal and WAL mode? | Yes: one native connection per `Database` |
| C03 | Does `onConfigure` apply it, and does it survive close and reopen? | Applied by `onConfigure`; gone after reopening without it |
| C04 | Does a second `openDatabase` with `singleInstance: true` return the same object? | Yes, and the setting is shared |
| C05 | Does a second `Database` with `singleInstance: false` inherit it? | **No**: it reads `0`, and a REPLACE on it loses the delete event |
| C06 | Does setting it inside a transaction take effect? | Yes |
| C07 | Does `db.insert(conflictAlgorithm: replace)` emit the delete with the pragma on? | Yes |
| C08 | Does an application trigger that updates its own table recurse with the pragma on (R-06)? | Yes: 5 updates instead of 2 |

**C09, Android-managed WAL.** With sqflite's `androidWalEnabled: true`,
Android opens a pool of connections. The REPLACE delete was still captured
on every API level, whether the pragma was set with `rawQuery` or in
`onConfigure`. But when it was set in `onConfigure`, 20 concurrent queries
of `PRAGMA recursive_triggers` read `0` on API 28 and later: reads can run
on pooled reader connections that never received the setting. A
verification step that reads the pragma back can therefore report the wrong
connection's value in this mode.

## 7. Consequences for the design (proposals)

These follow from the evidence. The owner accepted all five on 2026-12-28
(decision D-14); the requirements and specs they affect are updated when
that work is planned in M2.

1. **Feature floor (COMP-010).** Generated SQL must not use JSON functions,
   `->>`, `iif()`, window functions, UPSERT, `RETURNING` or `STRICT`,
   because API 24 lacks them (section 4). The value encoding (ADR-0012) is
   decided by experiment E5 with this constraint.
2. **Install-time self-test.** Because a broken trigger only fails at the
   application's next write (F17, P12), install and verification should
   run a write-and-roll-back self-test on each monitored table.
3. **Migrations (FR-023, R-07).** On Android 14 and later and on iOS a
   `DROP COLUMN` does not protect the triggers (P12). The migration helper
   must drop or regenerate capture triggers *before* schema changes, and
   `doctor` should detect triggers that reference missing columns.
4. **Configuring connections (FR-013, R-05).** The adapter should set
   `recursive_triggers` in `onConfigure` of every database it opens (C03),
   and document that other `Database` objects opened with
   `singleInstance: false` are not covered (C05). With
   `androidWalEnabled: true`, verification should check behaviour (a
   rolled-back REPLACE) rather than read the pragma back (C09).
5. **R-06** is confirmed (C08): enabling the pragma changes how
   self-updating application triggers behave, which supports keeping the
   opt-out from decision D-04.

## 8. Gaps

- **Physical devices and OEM builds (Q-04)** were not tested. All Android
  results are from Google emulator images on x86_64.
- **iOS 15.0 to 18.4.** Only iOS 18.5 and 26.5 were measured; downloading
  an older runtime in CI failed (section 3, D-15).
- **Android 16 QPR2 and Android 17** (SQLite 3.50) are not in the matrix.
- These are probes, not the conformance suite that COMP-001 and COMP-002
  require for a "supported" status; the compatibility matrix rows stay
  *target*.

## 9. Reproducing

Push a change under `experiments/m1-device-probe/` to a branch and the
[M1 probes workflow](../../.github/workflows/m1-probes.yml) runs every
environment. Each job prints its result files to the job log with their
SHA-256, and uploads them as an artifact. To run one environment locally,
see the [harness README](../../experiments/m1-device-probe/README.md).
