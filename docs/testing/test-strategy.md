# Test strategy

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

Every requirement maps to at least one verification method (see the
[traceability matrix](../project/traceability-matrix.md)). A requirement is
`verified` only when that method passes.

## 1. Test layers

| Layer | Runs on | What it covers | When |
|---|---|---|---|
| Unit | Dart VM | Event decoding, configuration validation, SQL generation, identifier quoting (including fuzzing), key encoding, error mapping, CLI question validation | Every PR |
| Core integration | Dart VM with `sqflite_common_ffi` (bundled or system SQLite) | Capture, rollback, savepoints, REPLACE, UPSERT, keys, `WITHOUT ROWID`, BLOBs, multiple connections, install/verify/uninstall, migrations, compaction | Every PR |
| Conformance | Each adapter's environment | The shared suite (FR-027) | Every PR on desktop; on emulators and simulators on a schedule and before release |
| CLI fixtures | Dart VM | Fixture projects from the charter: sqflite, Drift, sqlite3, multiple databases, custom abstraction, no SQLite, malformed pubspec, ambiguous code, user modifications, already configured, partial failure | Every PR touching the CLI |
| Crash consistency | Desktop; one Android emulator | Kill during write transactions, reopen, compare (NFR-003) | Nightly and before release |
| End-to-end example | Android emulator, iOS simulator | Open, write through normal API, read events, reopen, confirm committed events remain and rolled-back ones are absent, run diagnostics | Before release |
| Benchmarks | Desktop and device | NFR-005, NFR-006 | Manually and before release |

## 2. Quality gates for every PR

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test            # pure Dart packages
flutter analyze      # Flutter packages and examples
flutter test         # Flutter packages
```

Skipped or failing checks are reported in the PR description with the reason.

## 3. Principles

- Tests use temporary databases and never touch real user data.
- Each bug fix adds a regression test.
- Flaky tests are fixed or quarantined with an issue, never silently retried.
- Platform claims come only from the conformance suite on that platform.

## 4. M0 evidence

M0 contains no product code and therefore no product tests. Its only executable
evidence is the host probe in
[`experiments/m0-trigger-probe/`](../../experiments/m0-trigger-probe/RESULTS.md).
