# Provenance of the E1 to E3 results

Every other file in this directory is byte-for-byte a file that a job of the
[M1 probes workflow](../../../../.github/workflows/m1-probes.yml) printed to its
public job log. To check one, open the job log, copy the block between
`===M1-FILE-BEGIN <name> <sha256>===` and `===M1-FILE-END===`, and run
[`tool/extract_from_log.py`](../../tool/extract_from_log.py) on it: the script
decodes the block, verifies the SHA-256 and writes the file. The same files
were uploaded as workflow artifacts, which GitHub keeps for 90 days.

Each result document contains every suite that the producing revision
ran.

## Producing runs

- **Producing revision:** commit `f081a58` on
  `claude/project-thread-b5z0ow`, workflow run
  [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095)
  (2026-12-24).
- **iOS 18.5 files:** that run's iOS 18.5 job had not finished after 50
  minutes when these results were committed, so the `ios-oldest.*` files
  come from run
  [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696)
  at commit `449b00c` (the E4 and E7 branch). That commit's harness and
  `compat` and `connection` suites are identical to `f081a58`
  (`git diff f081a58 449b00c` touches only the E4 and E7 suites, the suite
  registry, the README and the workflow's suite list).
- **iOS 15.5 floor job:** failed in that run while downloading the runtime
  (see [compatibility results, section 3](../../../../docs/testing/compatibility-results.md#3-q-03-sqlite-on-ios)).

| File | SHA-256 | Workflow run, job |
|---|---|---|
| `android-api24.getprop.txt` | `c324ba24d47865667624b9e6f51ba1c46dc28eb4dd09004e4b15d96d36426656` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093435](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093435) |
| `android-api24.json` | `7487471a7a5a7865d89107f0dfd3326c80b270a8fe2c5ffec9cf50b2a7219e39` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093435](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093435) |
| `android-api28.getprop.txt` | `e2f7d889aae25bd7187be982575fcc00c046eba664e9750ba64ae0a685e03a5f` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093758](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093758) |
| `android-api28.json` | `3e25273df8503c5b13b0785679e83b6bcb10e885b45a5249fdbf752eb0365506` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093758](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093758) |
| `android-api30.getprop.txt` | `2383fc35ff97b70be1aa58753041d8bff33b6167ef6ee10af7d2afb8e1c60c82` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093539](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093539) |
| `android-api30.json` | `fa7409e03d2a99824c2735309ac9f45348a78197d2ec33ff0355554c99923e4f` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093539](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093539) |
| `android-api33.getprop.txt` | `ec15718135a27025a39d6af5dd248d31a65a394ecbafacebf140b89cb7217ff5` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093462](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093462) |
| `android-api33.json` | `4f6168672bafaa34633b66923b89d3ce5c4bb4baaf9361f725245519cb02e14d` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093462](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093462) |
| `android-api34.getprop.txt` | `0f6cac2220284d56aa02ff2a8c6c6b525790acef7593051a6f1e0dd044c27230` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093507](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093507) |
| `android-api34.json` | `8ed500bd9a2291badc0bbc1822143cb1c6d08fb5fba108ebe7cd1432cbdf7e1e` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093507](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093507) |
| `android-api35.getprop.txt` | `53b1ab1d09868eccb77a2f4784d8d4a77bfff2fb2e50364b6ab4bce1b6cfff80` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093764](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093764) |
| `android-api35.json` | `2a4697e993557fb873e336e34274935180fe7af9f1d430c0cdd9b6f8d60d7e1a` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093764](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093764) |
| `android-api36.getprop.txt` | `5d202b8d467be5dd84692299862418f4faa31214426bd350d08948ee93814424` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093842](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093842) |
| `android-api36.json` | `bc3d54e413a0fcf2c96b73d470e1f345996e3eb26a21a7258c57a756c8b9f43f` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093842](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093842) |
| `ios-newest.json` | `7e2cd2cf02714333d70848463973441a4c0c35dd606f6848dbe54f8a74baf4aa` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093572](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093572) |
| `ios-newest.runtimes.json` | `ddb5945f45cf4a753202b9b94f6f7c2f22e7be764c8a1ad8ceaa2ce154d5c597` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093572](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093572) |
| `ios-newest.sim.env` | `cdce67d9eb9df96670809e53cb773cb2b00bae29747c509f2aa8bbeca5895631` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093572](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093572) |
| `ios-newest.xcode.txt` | `18730ed2ae28a2c9cf0c2d5db549033a4f07089331391a7133b7b32187454fa9` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093572](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093572) |
| `ios-oldest.json` | `935253a9c997bd4d38aa68d7a05da99ff34631363d1cca42faef51a2ba12f251` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `ios-oldest.runtimes.json` | `c559e98279e8529b8b431a5400e4bd4f107ec2dce807d2c701cd8f654e1788b6` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `ios-oldest.sim.env` | `acbdff9239404bfbb30f10202a10af764f2addca43c75ee44d89af1052bf7382` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `ios-oldest.xcode.txt` | `a8be4f9af0a29137fe7e59b9928056d4a0df297bb46ba40f80eaa6b0ae982f12` | [51614527696](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696), [job 159534840073](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614527696/job/159534840073) |
| `linux-ffi.json` | `0b61df082bf5cb9a7039faf961be9a8d6baff477402c5a75964a608428f5ae45` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093667](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093667) |
| `linux-ffi.machine.txt` | `84ee4f3485c930835b5eb19e1fde3400162b714fca6b428861ba65328294499b` | [51614495095](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095), [job 159535093667](https://github.com/Anujit-Datta/sqlite_changefeed/actions/runs/51614495095/job/159535093667) |
