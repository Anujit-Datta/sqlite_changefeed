# Provenance of the E6 results

The result files in this directory are byte-for-byte files that jobs of the
[M1 probes workflow](../../../../.github/workflows/m1-probes.yml) printed to
their public job logs. To check one, copy the block between
`===M1-FILE-BEGIN <name> <sha256>===` and `===M1-FILE-END===` from the job
log and run [`tool/extract_from_log.py`](../../tool/extract_from_log.py) on
it: the script decodes the block, verifies the SHA-256 and writes the file.
The same files were uploaded as workflow artifacts.

`bench.csv` is derived, not logged: it was generated from the two JSON
files with
`python3 experiments/m1-device-probe/tool/bench_to_csv.py bench.csv android-api34-bench.json linux-ffi.json`.

## Producing run

- **Producing revision:** commit `3236616` on
  `claude/project-thread-b5z0ow-m1-e6`, workflow run
  [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756)
  (2026-12-24). The benchmark ran in the `linux-ffi` job and in the
  `android-bench` job (Android API 34 emulator, profile build). The other
  jobs of that run repeat experiments E1 to E5 and are not part of this
  directory.

| File | SHA-256 | Workflow run, job |
|---|---|---|
| `android-api34-bench.getprop.txt` | `d386432d78c326c190967341c4e205ee9da3c03c78e4f2f2e1b1c2016039da8d` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535327055](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535327055) |
| `android-api34-bench.json` | `1187204a9bdf50335a655c1c2c016112b856a9c76c7b1b55851d22e4b57c43bf` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535327055](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535327055) |
| `linux-ffi.json` | `08b142f374b167ee27c11e15ac975e21e2461b28fbde77b17cd916ae163246d8` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535326750](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535326750) |
| `linux-ffi.machine.txt` | `b65b7c61ca9b84d386f43170db189c1510a29171ff302b0af38f853b20a45f71` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535326750](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535326750) |
