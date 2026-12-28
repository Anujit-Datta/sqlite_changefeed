# Performance and benchmarks

| | |
|---|---|
| **Status** | Methodology approved (2026-12-23, decision D-13). **No performance claims are made.** |
| **Date** | 2026-12-17 |
| **Requirements** | NFR-005, NFR-006, NFR-007 |

## 1. What exists today

Host probe P15 timed 20,000 inserts in one transaction on a cloud Linux
container with SQLite 3.45.1: about 0.024 s without triggers and about
0.10 s with full-snapshot JSON triggers (4.1x and 4.3x in two runs, each the
best of three repetitions). This shows that
overhead is material and worth designing for. It is **not** a benchmark: one
machine, one table shape, one payload policy, no device, no variance analysis.

M1 ran the first slice of the suite below on the Linux host and an Android
API 34 emulator: see [benchmark results](../testing/benchmark-results.md).

## 2. Benchmark suite (to build in M1 and M2)

**Baseline:** the same workload on the same database with capture disabled.

| Dimension | Values |
|---|---|
| Operation | INSERT, UPDATE, DELETE, UPSERT |
| Batch shape | Single row per transaction; 100 and 10,000 rows per transaction |
| Row shape | 4 small columns; 20 columns; one 64 KiB TEXT; one 64 KiB BLOB |
| Payload policy | `keys`, `after`, `full` |
| Value encoding | Options from ADR-0012 |
| Journal mode | WAL, rollback (DELETE) |
| Platform | Linux desktop via `sqflite_common_ffi`; one Android emulator image per SQLite generation in scope; one physical Android device; iOS simulator |

**Metrics:** rows per second; p50 and p95 latency per transaction; database
and WAL size growth (bytes per event); install time for 10, 50 and 200
tables; read throughput for paged reads; compaction time and lock duration;
memory of the reading isolate.

## 3. Method

- At least 5 warm-up runs and 20 measured runs per cell; report median and
  interquartile range.
- Fresh database file per run; same page size and journal mode within a
  comparison.
- Record device model, OS version, SQLite version, Flutter and Dart versions.
- Publish raw data (CSV) with the summary in
  `docs/testing/benchmark-results.md`.

## 4. Release gates

Numeric gates are agreed with the owner after the first M1 results
(owner decision D-09, 2026-12-23). After those results the owner decided
(D-18, 2026-12-28) to set no numeric gate yet: in M2 the benchmark runs in
CI on every change as a regression signal, and absolute gates follow a
physical-device run. Until then, documentation may only state measured
results with their conditions.
