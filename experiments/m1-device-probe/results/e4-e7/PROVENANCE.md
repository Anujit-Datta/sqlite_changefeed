# Provenance of the E4 and E7 results

Every other file in this directory is byte-for-byte a file that a job of the
[M1 probes workflow](../../../../.github/workflows/m1-probes.yml) printed to
its public job log. To check one, copy the block between
`===M1-FILE-BEGIN <name> <sha256>===` and `===M1-FILE-END===` from the job
log and run [`tool/extract_from_log.py`](../../tool/extract_from_log.py) on
it: the script decodes the block, verifies the SHA-256 and writes the file.
The same files were uploaded as workflow artifacts. Each result document
contains every suite that the producing revision ran.

## Producing runs

- **Producing revision:** commit `449b00c` on
  `claude/project-thread-b5z0ow-m1-e4-e7`, workflow run
  [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696)
  (2026-12-24).
- **iOS 26.5 files:** that run's iOS 26.5 job had not finished after 50
  minutes when these results were committed, so the `ios-newest.*` files
  come from run
  [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216)
  at commit `cf2eebe` (the E5 branch, built on this one). `git diff 449b00c
  cf2eebe` touches only the E5 suite and decoders, the suite registry, the
  README and the workflow; the harness and the `suppression` and
  `grouping` suites are identical.

| File | SHA-256 | Workflow run, job |
|---|---|---|
| File | SHA-256 | Workflow run, job |
|---|---|---|
| `android-api24.getprop.txt` | `fa745a13cd64be5ebb5d161f1d5225259fd20e36cfe48c609943e22de72eb528` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840411](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840411) |
| `android-api24.json` | `05470650e7e03b8d1824afca3f0bbbf19bd5ad7e8963cdb54bc96d32669c579e` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840411](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840411) |
| `android-api28.getprop.txt` | `b6b15d1979f32ad8f282646ae8d2cecd882fb0fa14c984d6610c6df6a1cfefad` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840238](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840238) |
| `android-api28.json` | `c7395dfe4d7790a01b4b37ddad5d752086d2057f4279e79ab3f5fcd5aeede589` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840238](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840238) |
| `android-api30.getprop.txt` | `55e38b56db9a87b65b64654c532c12533c8a87d85f83165046b84b406621bbf5` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534839938](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534839938) |
| `android-api30.json` | `a6edebe255ac8a1e2af308482422f2ba349115a79f1da2a8e76789fe3fedeb24` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534839938](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534839938) |
| `android-api33.getprop.txt` | `4e6f98c887f445ef9e1efd443b8affd031ecc09981bfec2e6d404e3fac017c30` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534839814](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534839814) |
| `android-api33.json` | `8454cd3b676b6eef24766fbae267c85dce3a8016691c42ab9ec3419d3a8b304f` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534839814](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534839814) |
| `android-api34.getprop.txt` | `24a5ca68280c09e4192073bde01a392a9ebb29e43b6254f1b70bf456aab5dd72` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534839990](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534839990) |
| `android-api34.json` | `df0de30f74b92dc0e6d813854c3c37e46f86c28a60b6a652db05b8e6eb3d85d1` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534839990](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534839990) |
| `android-api35.getprop.txt` | `ac1dbb1c526c70b5eb02785eb402a7bd31905fd28ad843d0c2d61131500b7345` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840423](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840423) |
| `android-api35.json` | `f3880529b330fd5fece6b721fed986df4dc46c12f63886563a12d850d27d66d5` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840423](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840423) |
| `android-api36.getprop.txt` | `7ea1908b6e15cb281f02bdb6b0e8c51f651f72f864efc4809a30bbe074f90d04` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840222](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840222) |
| `android-api36.json` | `286fa82bdfeb32213397dd8f5cb252ffac127a2632090edd50db8056fe9958c3` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840222](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840222) |
| `ios-newest.json` | `d683b6fa02985c2d7df7a14a20d17ab274a973d4e298f948a46995b909bee736` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-newest.runtimes.json` | `ddb5945f45cf4a753202b9b94f6f7c2f22e7be764c8a1ad8ceaa2ce154d5c597` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-newest.sim.env` | `cdce67d9eb9df96670809e53cb773cb2b00bae29747c509f2aa8bbeca5895631` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-newest.xcode.txt` | `18730ed2ae28a2c9cf0c2d5db549033a4f07089331391a7133b7b32187454fa9` | [51614533216](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216), [job 159535437194](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614533216/job/159535437194) |
| `ios-oldest.json` | `935253a9c997bd4d38aa68d7a05da99ff34631363d1cca42faef51a2ba12f251` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `ios-oldest.runtimes.json` | `c559e98279e8529b8b431a5400e4bd4f107ec2dce807d2c701cd8f654e1788b6` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `ios-oldest.sim.env` | `acbdff9239404bfbb30f10202a10af764f2addca43c75ee44d89af1052bf7382` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `ios-oldest.xcode.txt` | `a8be4f9af0a29137fe7e59b9928056d4a0df297bb46ba40f80eaa6b0ae982f12` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `linux-ffi.json` | `699f942dd84d4bdf3ad0925051a4995edec93b8972aaec741db1e914e6d60179` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840149](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840149) |
| `linux-ffi.machine.txt` | `ef4e87aa72327e8a2663848d1ace6653f3a11403ab5ababb3c5423687879db24` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840149](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840149) |
