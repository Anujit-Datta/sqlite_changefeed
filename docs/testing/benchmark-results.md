# Benchmark results (M1, first slice)

| | |
|---|---|
| **Status** | First measurements for review. No performance claim is made from them; the owner decided on 2026-12-28 to set no numeric gate yet (D-18). |
| **Date** | 2026-12-24 |
| **Plan** | [Milestone M1](../plans/milestone-m1.md), experiment E6 |
| **Method** | [Performance and benchmarks](../specs/performance-and-benchmarks.md) |
| **Raw results** | [`experiments/m1-device-probe/results/e6/`](../../experiments/m1-device-probe/results/e6/), including [`bench.csv`](../../experiments/m1-device-probe/results/e6/bench.csv) (runs, jobs and SHA-256 in [`PROVENANCE.md`](../../experiments/m1-device-probe/results/e6/PROVENANCE.md)) |
| **Code** | [`suite_bench.dart`](../../experiments/m1-device-probe/lib/src/suite_bench.dart) |

## 1. What was measured

| Dimension | Values in this slice |
|---|---|
| Operation | INSERT, UPDATE, DELETE |
| Shape | 10,000 rows in one transaction (a `sqflite` batch); 1 row per transaction, 100 transactions per run |
| Row shape | `items(id INTEGER PRIMARY KEY, name TEXT, qty INTEGER, price REAL)` |
| Payload policy | `none` (no capture, the baseline), `keys`, `after` as `quote()` text, `after` as `json_object` text, `after` as a native shadow image row ([ADR-0012](../adr/0012-value-encoding-in-triggers.md), option 5) |
| Journal mode | WAL, with the platform's default `synchronous` (2, FULL, on both environments) |
| Runs | 5 warm-up and 20 measured runs per cell; fresh database file per run |
| Order | Policies interleaved within each run; the order rotates by one position per run |

`after` policies record the after-image for INSERT and UPDATE and only the
key for DELETE, so the DELETE rows compare key capture across policies.

## 2. Environments

| Environment | Hardware | Software | Build mode |
|---|---|---|---|
| `android-api34-bench` | Android 14 `google_apis` x86_64 emulator (2 vCPU) on a GitHub-hosted Ubuntu 24.04 runner | SQLite 3.39.2 (system), `sqflite` 2.4.8, Flutter 3.50.4 | Profile (AOT) |
| `linux-ffi` | GitHub-hosted Ubuntu 24.04 runner, 4 vCPU AMD EPYC 9V45 | SQLite 3.55.0 (bundled by `package:sqlite3`), `sqflite_common_ffi` 2.4.8, Flutter 3.50.4 | `flutter test` (JIT) |

Both are shared cloud machines. Run-to-run variation is large (see the
interquartile ranges in section 6), and an emulator's disk and CPU differ
from a phone's. These numbers show orders of magnitude and relative cost on
these machines only.

## 3. Results: elapsed time per run (median of 20)

Ratios are each policy's median divided by the baseline's median in the
same cell.

**Android API 34 emulator**

| Cell | none | keys | after, quote() | after, JSON | after, shadow |
|---|---|---|---|---|---|
| INSERT, 10,000 rows | 217.1 ms | 253.2 ms (1.17x) | 281.6 ms (1.30x) | 239.4 ms (1.10x) | 247.2 ms (1.14x) |
| UPDATE, 10,000 rows | 120.5 ms | 158.0 ms (1.31x) | 179.1 ms (1.49x) | 175.8 ms (1.46x) | 172.0 ms (1.43x) |
| DELETE, 10,000 rows | 91.3 ms | 130.3 ms (1.43x) | 132.2 ms (1.45x) | 134.0 ms (1.47x) | 134.7 ms (1.48x) |
| INSERT, 100 x 1 row | 68.2 ms | 55.6 ms (0.82x) | 54.8 ms (0.80x) | 56.3 ms (0.83x) | 53.6 ms (0.79x) |
| UPDATE, 100 x 1 row | 69.8 ms | 54.8 ms (0.79x) | 58.3 ms (0.84x) | 55.2 ms (0.79x) | 53.7 ms (0.77x) |
| DELETE, 100 x 1 row | 70.6 ms | 55.3 ms (0.78x) | 55.8 ms (0.79x) | 54.8 ms (0.78x) | 55.2 ms (0.78x) |

**Linux host**

| Cell | none | keys | after, quote() | after, JSON | after, shadow |
|---|---|---|---|---|---|
| INSERT, 10,000 rows | 40.4 ms | 78.3 ms (1.94x) | 90.1 ms (2.23x) | 87.2 ms (2.16x) | 90.3 ms (2.24x) |
| UPDATE, 10,000 rows | 42.7 ms | 81.3 ms (1.90x) | 94.1 ms (2.20x) | 91.2 ms (2.14x) | 93.5 ms (2.19x) |
| DELETE, 10,000 rows | 30.8 ms | 65.9 ms (2.14x) | 67.4 ms (2.19x) | 67.4 ms (2.19x) | 66.4 ms (2.16x) |
| INSERT, 100 x 1 row | 32.4 ms | 35.6 ms (1.10x) | 34.1 ms (1.05x) | 33.4 ms (1.03x) | 38.3 ms (1.18x) |
| UPDATE, 100 x 1 row | 30.8 ms | 33.8 ms (1.10x) | 33.8 ms (1.10x) | 33.8 ms (1.10x) | 35.9 ms (1.17x) |
| DELETE, 100 x 1 row | 29.9 ms | 34.2 ms (1.14x) | 33.5 ms (1.12x) | 33.5 ms (1.12x) | 32.6 ms (1.09x) |

Per-transaction latency for the single-row cells (median of the runs'
p50 and p95) is in the raw results; on the emulator it is about 0.5 to
0.7 ms at p50 and 0.8 to 0.9 ms at p95 for every policy.

## 4. Results: log growth

WAL bytes written by the 10,000-row INSERT, from the first measured run,
divided by 10,000. The change-log text columns are reported separately in
the raw results.

| Policy | Android API 34 | Linux |
|---|---|---|
| none | 29 B per row (table only) | 29 B per row |
| keys | +24 B per event | +24 B per event |
| after, quote() | +53 B per event | +53 B per event |
| after, JSON | +82 B per event | +82 B per event |
| after, shadow | +57 B per event | +57 B per event |

## 5. Reading the results

1. **Capture costs roughly 1.1x to 1.5x a bulk write through `sqflite` on
   the emulator, and about 2x on the Linux host.** On the host the SQLite
   work dominates, so one extra row per event roughly doubles it. On the
   emulator the platform channel and batch transfer take a large share of
   the time, so the same extra work is a smaller fraction.
2. **The choice of row image barely matters for time.** `keys` accounts for
   most of the overhead; the three `after` variants differ by less than
   their interquartile ranges on both environments. This supports choosing
   the encoding on exactness ([ADR-0012](../adr/0012-value-encoding-in-triggers.md)).
3. **Size differs more than time.** JSON images cost about 50 percent more
   log bytes than `quote()` text or a shadow row.
4. **Single-row transactions on the emulator are faster with capture than
   without (0.77x to 0.84x).** This is unexplained. It persisted after the
   policy order was rotated, so it is not simply the first-position effect
   seen in an earlier run. A plausible cause is how WAL commits and file
   syncs behave on the emulator's virtual disk when the transaction writes
   more pages, but this was not tested. It must not be read as "capture
   makes writes faster"; it needs a physical device before any conclusion.

## 6. Spread

Interquartile ranges, from the raw results (milliseconds):

| Cell | Android: none | Android: after, shadow | Linux: none | Linux: after, shadow |
|---|---|---|---|---|
| INSERT, 10,000 rows | 153.3 to 277.3 | 200.3 to 275.9 | 38.0 to 42.2 | 88.9 to 93.1 |
| UPDATE, 10,000 rows | 115.1 to 129.9 | 165.4 to 181.5 | 40.1 to 44.0 | 91.5 to 95.9 |
| DELETE, 10,000 rows | 88.5 to 92.5 | 127.7 to 138.4 | 26.1 to 32.3 | 64.1 to 69.8 |

The Android bulk INSERT baseline spreads widely, so its ratios carry the
most uncertainty.

## 7. Not measured yet

From the [benchmark plan](../specs/performance-and-benchmarks.md#2-benchmark-suite-to-build-in-m1-and-m2),
still open for M2: UPSERT; 100-row transactions; 20-column, 64 KiB TEXT and
64 KiB BLOB row shapes; the `full` policy; rollback-journal mode; one
emulator per SQLite generation; a physical Android device and an iOS
simulator; install time, paged reads, compaction and memory.

## 8. Decision request D-18

**D-18: numeric performance gates (D-09 deferred them to after M1).**
These results come from shared cloud machines and one emulator, and the
single-row emulator result is unexplained, so they are not a sound basis
for release gates. Recommendation: set no numeric gate yet; in M2, run this
benchmark in CI on every change as a regression signal (alert when a
policy's ratio to the baseline grows by more than an agreed margin), and
set absolute gates after a physical-device run. The alternative is to
adopt provisional gates now, for example "`after` costs at most 2.5x the
baseline for 10,000-row inserts on the Linux host".

**Decided 2026-12-28:** the owner accepted the recommendation ("Accept
all").

## 9. Reproducing

The [M1 probes workflow](../../.github/workflows/m1-probes.yml) runs the
benchmark on the Linux host (`linux-ffi` job) and on an Android API 34
emulator in profile mode (`android-bench` job). To convert result files to
CSV and to the tables above, run
`python3 experiments/m1-device-probe/tool/bench_to_csv.py OUT.csv RESULT.json...`.
