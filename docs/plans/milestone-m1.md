# Milestone M1 plan: core technical proof

| | |
|---|---|
| **Status** | Proposed, awaiting approval (decision requests D-11, D-13) |
| **Date** | 2026-12-17 |

## Goal

Replace the remaining assumptions behind the event model and trigger strategy
with reproducible evidence on real target platforms, **before** any public
API is written. M1 produces experiments and documents, not packages.

## Scope

| # | Experiment | Answers | Requirements and risks |
|---|---|---|---|
| E1 | Run the trigger probe (ported to Dart) through sqflite on Android emulator images for API 24, 28, 30, 33, 34, 35 and 36 | Feature availability, including JSON functions (Q-01); behaviour of P01 to P16 on device SQLite | COMP-001, COMP-010, R-20 |
| E2 | Same on iOS simulators for the oldest and newest supported iOS | iOS SQLite versions (Q-03) | COMP-002 |
| E3 | sqflite connection model and `recursive_triggers` | Can the adapter configure every connection? (Q-02) | FR-013, R-05 |
| E4 | Remote-apply suppression under a concurrent writer | Is the flag design correct? | FR-024, R-10 |
| E5 | Encoding comparison: JSON versus `quote()` | Overhead, bytes per event, round-trip exactness, BLOB handling | ADR-0012, FR-012, R-19 |
| E6 | First benchmark slice (insert, update, delete; 1 and 10,000 rows; `keys` and `after`; WAL) on Linux FFI and one Android emulator | Order of magnitude of overhead per policy | NFR-005, R-02 |
| E7 | Transaction grouping candidate | Feasibility of FR-025 | R-11 |

## Deliverables

- `experiments/m1-*/` with code, raw results and environment details.
- `docs/testing/compatibility-results.md` with per-platform findings.
- `docs/testing/benchmark-results.md` with methodology and first numbers.
- Updated ADR-0012 (decided on evidence) and any requirement changes.
- One PR per experiment group, each documentation and experiment only.

## Out of scope

Public API, package publishing, CLI, any change to an application.

## Environment needed

Flutter stable with Android emulator images and Xcode simulators. The cloud
environment used for M0 has neither; M1 runs either in CI (GitHub Actions
macOS and Linux runners with emulators) or on the owner's machine. Choosing
where is part of D-13.
