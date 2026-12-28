# M1 device probe harness

> **Status:** non-production experiment for milestone M1
> ([plan](../../docs/plans/milestone-m1.md)). This is not a package, not a
> reference implementation and never published. Code here may take shortcuts
> that product code must not.

A small Flutter app whose integration test runs SQLite probes through
`sqflite` on Android emulators and iOS simulators, and through
`sqflite_common_ffi` on the Linux host. Each run produces one JSON result
document. Probes record what they observe; interpretation lives in the
documents that cite them.

## Suites

| Suite | Experiment | File |
|---|---|---|
| `compat` | E1, E2: SQLite features (F01 to F17) and trigger behaviour (P01 to P14, P16) | [`lib/src/suite_compat.dart`](lib/src/suite_compat.dart) |
| `connection` | E3: connection model and `recursive_triggers` (C01 to C09) | [`lib/src/suite_connection.dart`](lib/src/suite_connection.dart) |
| `suppression` | E4: remote-apply suppression under a concurrent writer (S01 to S07, S06 in two variants) | [`lib/src/suite_suppression.dart`](lib/src/suite_suppression.dart) |
| `encoding` | E5: JSON versus `quote()` value encoding, including native-value alternatives (V01 to V04), decoders in [`lib/src/codecs.dart`](lib/src/codecs.dart) with unit tests | [`lib/src/suite_encoding.dart`](lib/src/suite_encoding.dart) |
| `bench` | E6: first benchmark slice (insert, update, delete; 1 and 10,000 rows per transaction; no capture, `keys`, `after` as `quote()` text, JSON text or a native shadow row; WAL). Not run by default. | [`lib/src/suite_bench.dart`](lib/src/suite_bench.dart) |
| `grouping` | E7: transaction grouping candidate (G01 to G06) | [`lib/src/suite_grouping.dart`](lib/src/suite_grouping.dart) |

The behaviour probes are a Dart port of
[`experiments/m0-trigger-probe`](../m0-trigger-probe/), with keys and row
images encoded by `quote()` so that missing JSON support cannot hide other
results. P15 (indicative timing) is replaced by the benchmark experiment E6.

## Running

CI runs everything: [`.github/workflows/m1-probes.yml`](../../.github/workflows/m1-probes.yml).
To run locally (Flutter 3.50.4):

```bash
cd experiments/m1-device-probe
flutter pub get

# Host, through sqflite_common_ffi:
M1_SUITES=compat,connection,suppression,encoding,grouping M1_OUT=build/host.json flutter test test/host_ffi_test.dart

# A connected emulator, simulator or device, through sqflite:
M1_OUT=build/device.json flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/m1_test.dart \
  --dart-define=M1_SUITES=compat,connection,suppression,encoding,grouping --dart-define=M1_LABEL=my-device
```

`M1_SUITES` is a comma-separated list; names this revision does not contain
are listed under `suites_not_in_this_revision` in the output instead of
failing the run.

In CI, `flutter drive` runs under
[`.github/scripts/run_drive.py`](../../.github/scripts/run_drive.py). On some
Android API 34 emulator runs the probes passed but the driver never received
the result document, and `flutter drive` waited until the job timed out. The
device therefore also prints the document to its console (gzip and base64
between `M1-DEVICE` markers), and the wrapper writes that copy to `M1_OUT` when
the driver has not delivered it two minutes after the tests pass. A result
recovered this way has a `.recovered.txt` note beside it. The wrapper also
runs `flutter drive` once more when it fails or prints nothing for ten minutes
before the tests pass (an iOS simulator launch that never returned, an emulator
that went offline, a dependency download refused with HTTP 429). It changes no
probe; it only makes sure a passing run keeps its result.

## Result documents

Each document (`schema: sqlite_changefeed.m1-results/1`) holds:

- `environment`: adapter, pinned package versions, Dart version, OS, SQLite
  version and source id, compile options, and connection defaults.
- `results`: one entry per suite, each a list of observations with `id`,
  `question`, `reference`, `observed`, optional `error`, and `elapsed_ms`.

Committed raw results are in [`results/`](results/), one directory per
experiment group, each with a `PROVENANCE.md` recording the workflow run,
job and SHA-256 of every file.

## Tools

| Script | Purpose |
|---|---|
| [`tool/extract_from_log.py`](tool/extract_from_log.py) | Decodes the result files a CI job printed to its log and checks their SHA-256 |
| [`tool/summarize.py`](tool/summarize.py) | Prints one Markdown table per probe across several result files |
| [`tool/bench_to_csv.py`](tool/bench_to_csv.py) | Converts benchmark results to CSV and the summary tables in the benchmark results |
