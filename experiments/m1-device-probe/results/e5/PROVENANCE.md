# Provenance of the E5 results

Every other file in this directory is byte-for-byte a file that a job of the
[M1 probes workflow](../../../../.github/workflows/m1-probes.yml) printed to
its public job log. To check one, copy the block between
`===M1-FILE-BEGIN <name> <sha256>===` and `===M1-FILE-END===` from the job
log and run [`tool/extract_from_log.py`](../../tool/extract_from_log.py) on
it: the script decodes the block, verifies the SHA-256 and writes the file.
The same files were uploaded as workflow artifacts. Each result document
contains every suite that the producing revision ran.

## Producing runs

- **Producing revision:** commit `cf2eebe` on
  `claude/project-thread-b5z0ow-m1-e5`, workflow run
  [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216)
  (2026-12-24).
- **iOS 18.5 files:** that run's iOS 18.5 job had not finished when these
  results were committed, so the `ios-oldest.*` files come from run
  [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756)
  at commit `3236616` (the E6 branch, built on this one). `git diff cf2eebe
  3236616` touches only the benchmark suite, the suite registry, the README
  and the workflow; the harness, the decoders and the `encoding` suite are
  identical.

| File | SHA-256 | Workflow run, job |
|---|---|---|
| `android-api24.getprop.txt` | `36139af351c9d157b9473af673a5b87f6ffc1df1a2e0b0804cc6f2b957a151c8` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436938](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436938) |
| `android-api24.json` | `5d70b21fc9604f64f54a5a3e17953d93d251c62d8ab90bdb780b762461890544` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436938](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436938) |
| `android-api28.getprop.txt` | `c9d256a0fa21a9001952753fbcbdc041da6e42fa17b3522bd07a15eec57dd5b7` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437016](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437016) |
| `android-api28.json` | `bc705ca2143f044cc1e927ada054ff76f9f3bbecaf98141a84c84f5723b412e3` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437016](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437016) |
| `android-api30.getprop.txt` | `b6d07c13fb02101286c0843091b34f0787c1323542f7d10799b6f3046a1242a3` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436752](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436752) |
| `android-api30.json` | `59aeac16b5d0c65e8646d4b3b5f531acbdadfebc504d9417c86914b932bb1004` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436752](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436752) |
| `android-api33.getprop.txt` | `b619835aaebc87400a5f39ade396491a66a5d5866cb86310b0870af17669886f` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437442](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437442) |
| `android-api33.json` | `dc75f6d9153b130c109879c920e4705bd7545fa6bd4ac6310da015884271c96b` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437442](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437442) |
| `android-api34.getprop.txt` | `a0b4140e7d85b64519c7bb83147a78c3c51768211d7545e3fd1e630a42e5f3ac` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436958](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436958) |
| `android-api34.json` | `a8f59e7f07f8d20635ff359e96436d4c7392a715b4f0045f18063e09eb3dac63` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436958](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436958) |
| `android-api35.getprop.txt` | `09f1f7b4053f3a3e4f6b18fd948c8937bd042e667481e22edf1a3e83514e7003` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437343](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437343) |
| `android-api35.json` | `5a1fa173b694e8adb467933d0890eae8fcde261e3cc2742539a5be3a9103f34b` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437343](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437343) |
| `android-api36.getprop.txt` | `415347278124f3a6735ad880cd9ed643d1ac8abb8c4a17d2e18b9721e34bad64` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436917](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436917) |
| `android-api36.json` | `228fe6ed474748ecfa72359f2c49f98715b2e7ed61105c72b11e133ef91f232c` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436917](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436917) |
| `ios-newest.json` | `d683b6fa02985c2d7df7a14a20d17ab274a973d4e298f948a46995b909bee736` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-newest.runtimes.json` | `ddb5945f45cf4a753202b9b94f6f7c2f22e7be764c8a1ad8ceaa2ce154d5c597` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-newest.sim.env` | `cdce67d9eb9df96670809e53cb773cb2b00bae29747c509f2aa8bbeca5895631` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-newest.xcode.txt` | `18730ed2ae28a2c9cf0c2d5db549033a4f07089331391a7133b7b32187454fa9` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-oldest.json` | `23af7e02d1d18aa1a817314b20994c8875fa208827547581e1dd5a038641c3f6` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535327126](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535327126) |
| `ios-oldest.runtimes.json` | `c559e98279e8529b8b431a5400e4bd4f107ec2dce807d2c701cd8f654e1788b6` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535327126](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535327126) |
| `ios-oldest.sim.env` | `acbdff9239404bfbb30f10202a10af764f2addca43c75ee44d89af1052bf7382` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535327126](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535327126) |
| `ios-oldest.xcode.txt` | `a8be4f9af0a29137fe7e59b9928056d4a0df297bb46ba40f80eaa6b0ae982f12` | [51614537756](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756), [job 159535327126](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614537756/job/159535327126) |
| `linux-ffi.json` | `d0f570a8ef25afe2bee4174304e68fddadc8a09824a5c54357a87bfaf5d2cffe` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436392](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436392) |
| `linux-ffi.machine.txt` | `a26053b126f2146a6bf7364ea69ba060e304adacc22197ec3eab5124832161e7` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535436392](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535436392) |
