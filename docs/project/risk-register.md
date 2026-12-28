# Risk register

| | |
|---|---|
| **Status** | Maintained from M0 onward |
| **Date** | 2026-12-17, updated 2026-12-28 with M1 results and decisions |

Likelihood and impact use **L**ow, **M**edium, **H**igh. "Validated" means a
mitigation has evidence behind it; today no mitigation is validated on a
target platform.

| ID | Risk | Why it matters | L | I | Mitigation | Owner of next step | Validated? |
|---|---|---|---|---|---|---|---|
| R-01 | Missed writes | Capture silently incomplete for some objects or write paths | M | H | Trigger-based design (ADR-0002); exclusions reported (FR-010); conformance suite | Agent, M1 | Host probe only |
| R-02 | Write amplification and log growth | Slower writes, larger database | H | M | Payload policies, compaction, benchmarks before claims (NFR-005, NFR-006) | Agent, M1 | Indicative only (P15) |
| R-03 | Primary-key changes mishandled | Consumers apply an update to the wrong row | L | H | `previousKey` field (ADR-0004); consumer guidance | Agent, M2 | No |
| R-04 | Trigger or table name collisions | Breaks app triggers or product install | L | M | Reserved `_cf_` prefix, ownership records, `name_conflict` error (ADR-0007) | Agent, M2 | No |
| R-05 | Adapter cannot configure every connection | `recursive_triggers` off somewhere, REPLACE gap | M | M | Set the pragma in `onConfigure`; adapter reports what it controls; DX-007 warning (ADR-0008) | Agent, M3 | M1: works for the adapter's `Database`; a second `Database` is not covered (C05) |
| R-06 | Enabling recursive triggers changes app trigger behaviour | App triggers that write to their own table start to recurse | L | H | Opt-out; documentation; owner decision D-04 (on by default, 2026-12-23) | Owner | Risk confirmed in M1 (C08) |
| R-07 | Schema drift | New or changed columns not captured, stale payload keys, blocked migrations | H | H | Migration helper, fingerprints, `doctor` (FR-021, FR-023); probes P12, P13 | Agent, M2 | M1 probes on every target; see R-23 |
| R-08 | Unsafe automatic edits by the CLI | Broken app code | M | H | Dry run, checksums, backups, explicit apply (FR-032, FR-033) | Agent, M4 | No |
| R-09 | BLOB and large values | Capture aborts writes (P10) or bloats log | M | H | Native shadow images copy BLOBs unchanged; size limit marker (FR-012, ADR-0012) | Agent, M2 | M1: 64 KiB BLOB and TEXT exact on every environment (V04) |
| R-10 | Remote-apply suppression flaw | Echo loops, or local writes not captured | M | H | Transaction-scoped flag; one guarded scope that clears it before commit; stuck-flag check on open and in `doctor` (FR-024, D-16) | Agent, M3 | M1: correct under concurrency on every environment; residual risk is a scope that commits with the flag set (S03) |
| R-11 | No transaction identifier in SQLite | Consumers cannot apply groups atomically | M | M | Counter in `_cf_context` set by the adapter's transaction wrapper; `NULL` means group unknown (FR-025, D-16) | Agent, M3 | M1: candidate exact for adapter transactions (G01 to G04); same residual risk as R-10 (G05) |
| R-12 | Incorrect code detection | Wrong integration plan | H | M | Evidence and confidence per finding; manual route (FR-030) | Agent, M4 | No |
| R-13 | ORM scope creep | Effort diverted from the core | M | M | Separate, deferred package (ADR-0010) | Owner | — |
| R-14 | Sensitive payload retention | Personal data copied and kept longer | M | H | `keys` policy, exclusions, compaction, documentation (SEC-004, SEC-005) | Agent, M2 | No |
| R-15 | Mobile CI cost and flakiness | Conformance on devices is slow or unreliable | M | M | Desktop FFI in every PR; emulator jobs on schedule and before release | Agent, M3 | No |
| R-16 | Rowid instability for opt-in tables | VACUUM changes identities | L | M | Opt-in only, documented (ADR-0004) | Agent, M2 | Documented by sqlite.org |
| R-17 | Name or trademark conflict | Forced rename after publication | L | M | Trademark search before first publish; pub.dev re-check | Owner | Partially (pub.dev names free on 2026-12-17) |
| R-18 | Premature native code | Build complexity without benefit | L | L | No Rust in core (ADR-0011) | — | — |
| R-19 | Encoding correctness | Values decoded with wrong type or precision | M | H | Native shadow images (ADR-0012, accepted); REAL key columns rejected; property tests | Agent, M2 | M1: shadow images exact on every environment; text encodings are not (V02, V04) |
| R-20 | Platform SQLite fragmentation | Old or OEM-modified SQLite behaves differently | M | H | SQL feature floor (COMP-010); emulator matrix; device probes (Q-04) | Agent, M1 | Emulators and simulators in M1; physical and OEM devices open (Q-04) |
| R-21 | Event semantics misunderstood | Consumers assume latest-state when log is mutation-based, or the reverse | M | M | Explicit semantics in the event model; tests of repeated updates | Agent, M2 | No |
| R-22 | Single-maintainer project | Slow reviews, bus factor | M | M | Small PRs, clear docs, CI gates | Owner | — |
| R-23 | `DROP COLUMN` does not protect capture triggers on Android 14+ and iOS | With `legacy_alter_table` on by default, dropping a captured column succeeds and the app's next write to the table fails (M1, P12) | M | H | Migration helper drops or regenerates triggers before schema changes; install and `doctor` self-test (decision D-14, 2026-12-28) | Agent, M2 | Found in M1 |
| R-24 | A second `Database` on the same file blocks sqflite's shared native thread on Android | While it waits for the write lock, the transaction holding the lock cannot continue until the wait times out (M1, S04) | M | M | Adapter uses the app's single `Database` and never opens a second one; documented (D-16) | Agent, M3 | Found in M1 |
