# Decision log

| | |
|---|---|
| **Status** | All 13 M0 decision requests accepted on 2026-12-23; M1 decision requests accepted on 2026-12-28 |
| **Date** | 2026-12-17, updated 2026-12-28 |

Each request lists the options, the agent's recommendation and what it
blocked. On 2026-12-23 the repository owner accepted every recommendation
("Accept all", in reply to the numbered list of D-01 to D-13). The outcomes
are recorded in [Recorded decisions](#recorded-decisions); the related
requirements moved to `approved` and ADRs 0001 to 0011 to `Accepted`.

## M0 decision requests

### D-01: Project license (blocks: LICENSE file, first package publish)

| Option | Notes |
|---|---|
| **Apache-2.0** (recommended) | Permissive, with an explicit patent grant and contribution terms; common for infrastructure libraries (SQLite Sync, `sqlite_crdt` use it). Slightly longer; needs a NOTICE file only if notices are added. |
| MIT | Shortest and most familiar; used by `package:sqlite3`. No explicit patent grant. |
| BSD-3-Clause | Matches the Dart SDK's own style; no explicit patent grant. |

Recommendation: **Apache-2.0**, because companies adopting a data-layer
library in commercial point-of-sale apps tend to value the patent grant. Any
of the three is compatible with sqflite (BSD-2-Clause) and `package:sqlite3`
(MIT). This is a legal choice that only the owner can make (charter Category C).

### D-02: Package boundaries and names (blocks: M2 scaffolding)

Recommendation: one repository using pub workspaces with three P0 packages,
`sqlite_changefeed` (core, pure Dart), `sqlite_changefeed_sqflite`,
`sqlite_changefeed_cli` (executable `changefeed`), with `package:args` and
`package:analyzer` allowed in the CLI only. Alternative: a single package.
See [ADR-0001](../adr/0001-package-naming-and-monorepo-layout.md) and
[ADR-0009](../adr/0009-cli-implementation-and-protocol.md).

### D-03: Default payload policy (blocks: event model, M1 benchmarks)

Options: `keys`, `after` (recommended), `full`. Per-table override and column
exclusion in all cases. See [ADR-0003](../adr/0003-event-payload-policy.md).

### D-04: `recursive_triggers` default in the sqflite adapter (blocks: FR-013)

| Option | Effect |
|---|---|
| **On by default, with opt-out** (recommended) | REPLACE-conflict deletions are captured; apps whose own triggers rely on it being off must opt out |
| Off by default, opt-in | App trigger behaviour never changes; REPLACE deletions are missed unless the app opts in; `doctor` warns |

See [ADR-0008](../adr/0008-connection-model.md) and host probe P04.

### D-05: First adapter (blocks: M3)

Recommendation: **sqflite**, as in the charter, because existing apps are the
primary audience and sqflite is the most-used Flutter SQLite package (pub.dev,
2026-12-17: 5,584 likes and about 4.4 million downloads in 30 days). The
alternative, `package:sqlite3` (about 4.3 million downloads in 30 days,
bundled modern SQLite), would simplify the SQL feature floor but serve fewer
existing apps directly; it is planned for M5.

### D-06: Tables without a primary key (blocks: FR-008)

Options: reject always; **reject by default with explicit rowid opt-in**
(recommended); always use rowid. See [ADR-0004](../adr/0004-row-identity-and-keys.md).

### D-07: Remote-apply suppression in P0 (blocks: FR-024 priority)

Recommendation: keep it **P0**, because any two-way use needs it, and
validate the proposed transaction-scoped flag in M1. Alternative: P1, which
makes the first release one-way (upload only).

### D-08: Default retention (blocks: FR-017, FR-018)

Recommendation: **keep events until acknowledged by every registered
consumer; never auto-delete unacknowledged events**; optional limits only
warn. See [ADR-0005](../adr/0005-change-log-schema-and-retention.md).

### D-09: Performance budget (blocks: NFR-005 release gates)

Recommendation: **set numeric gates after M1 measurements** on at least one
Android emulator and one desktop, rather than guessing now.

### D-10: Minimum SDK (blocks: package scaffolding)

Recommendation: core and CLI **Dart `>=3.10.0`** (same floor as
`package:sqlite3` and Drift); sqflite adapter follows sqflite's floor (Dart
`^3.12.0`, Flutter `>=3.44.0` for sqflite 2.4.7). Alternative: one floor for
all packages at sqflite's level, which is simpler but excludes pure-Dart users
on Dart 3.10 and 3.11.

### D-11: M1 experiment plan for value encoding (blocks: ADR-0012)

Recommendation: approve the M1 plan in
[`docs/plans/milestone-m1.md`](../plans/milestone-m1.md) to measure JSON
versus `quote()` encoding on Android API 24 to 33 emulators and iOS
simulators, then decide ADR-0012 on evidence.

### D-12: Code of conduct and contact (blocks: CODE_OF_CONDUCT.md)

Recommendation: adopt the **Contributor Covenant 2.1** in a follow-up PR once
the owner chooses a reporting contact (for example a dedicated project email
address). The agent did not add a contact address, because that is personal
information only the owner should choose to publish.

### D-13: Approve the baseline and the first implementation scope (blocks: M1)

Recommendation: approve the requirements baseline (all `proposed` items, with
any changes from D-01 to D-12) and the M1 scope in
[`docs/plans/milestone-m1.md`](../plans/milestone-m1.md).

## M1 decision requests

On 2026-12-28 the repository owner accepted every M1 recommendation
("Accept all", in reply to the list of D-14 to D-18). D-16 to D-18 are
described in the results documents of their experiments; each request
keeps its text as asked; the outcome is in
[Recorded decisions](#recorded-decisions).

### D-14: Design consequences of E1 to E3 (blocks: M2 trigger generator and migration helper)

Evidence: [compatibility results, section 7](../testing/compatibility-results.md#7-consequences-for-the-design-proposals).
Recommendation: accept all five proposals there: the SQL feature floor
without JSON and newer syntax, an install-time write-and-roll-back
self-test, regenerating triggers before schema changes (new risk R-23),
setting `recursive_triggers` in `onConfigure` with behavioural
verification, and keeping the D-04 opt-out.

### D-15: iOS versions below 18.5 (blocks: the COMP-002 evidence statement)

GitHub's macOS images ship iOS 18.5 as the oldest simulator runtime, and
downloading the iOS 15.5 runtime in CI failed (`xcodebuild` exit code 70).
Options: (a) state iOS 18.5 and later as measured and keep 15.0 to 18.4 as
an open gap (recommended for now); (b) keep trying older runtimes in CI;
(c) the owner runs the probe on an older device or simulator. The failing
CI job is marked `continue-on-error`; option (a) would also remove it.

## Recorded decisions

| Date | Decision | By | Source |
|---|---|---|---|
| 2026-12-17 | Product name "SQLite change feed", package `sqlite_changefeed`, repository `sqlite_changefeed` | Owner | Project conversation |
| 2026-12-23 | D-01: license is **Apache-2.0**; `LICENSE` added | Owner | "Accept all" |
| 2026-12-23 | D-02: three P0 packages in a pub workspace; `package:args` and `package:analyzer` allowed in the CLI only (ADR-0001, ADR-0009) | Owner | "Accept all" |
| 2026-12-23 | D-03: default payload policy `after`, with per-table override and column exclusion (ADR-0003) | Owner | "Accept all" |
| 2026-12-23 | D-04: the sqflite adapter turns `recursive_triggers` on by default, with an opt-out (ADR-0008) | Owner | "Accept all" |
| 2026-12-23 | D-05: sqflite is the first adapter (M3); `package:sqlite3` follows in M5 | Owner | "Accept all" |
| 2026-12-23 | D-06: tables without a primary key are rejected unless the app opts in to rowid identity (ADR-0004) | Owner | "Accept all" |
| 2026-12-23 | D-07: remote-apply suppression (FR-024) stays P0, validated in M1 | Owner | "Accept all" |
| 2026-12-23 | D-08: events are kept until every registered consumer acknowledges them; limits only warn (ADR-0005) | Owner | "Accept all" |
| 2026-12-23 | D-09: numeric performance gates are set after M1 measurements | Owner | "Accept all" |
| 2026-12-23 | D-10: core and CLI require Dart `>=3.10.0`; the sqflite adapter follows sqflite's floor | Owner | "Accept all" |
| 2026-12-23 | D-11: the M1 encoding experiment plan is approved; ADR-0012 is decided on its evidence | Owner | "Accept all" |
| 2026-12-23 | D-12: Contributor Covenant 2.1 adopted; `CODE_OF_CONDUCT.md` added with the reporting contact the owner chose | Owner | "Accept all", then the contact address |
| 2026-12-23 | D-13: the M0 requirements baseline and the M1 scope are approved | Owner | "Accept all" |
| 2026-12-28 | D-14: the five E1 to E3 design consequences are adopted: SQL feature floor without JSON and newer syntax, install-time write-and-roll-back self-test, triggers regenerated before schema changes, `recursive_triggers` set in `onConfigure` with behavioural verification, D-04 opt-out kept | Owner | "Accept all" (M1) |
| 2026-12-28 | D-15: iOS 18.5 and later are stated as measured; iOS 15.0 to 18.4 stay an open gap; the iOS 15.5 download job is removed from CI | Owner | "Accept all" (M1) |
| 2026-12-28 | D-16: the `_cf_context` flag is kept for FR-024 and the counter candidate adopted for FR-025, with one guarded scope, a stuck-flag check, one connection per database file, and `NULL` meaning group unknown ([concurrency results](../testing/concurrency-results.md)) | Owner | "Accept all" (M1) |
| 2026-12-28 | D-17: ADR-0012 accepted: native shadow images for row images, keys as `quote()` text in `pk`, REAL key columns rejected unless the table uses the rowid opt-in, NUL-in-TEXT documented as an adapter limitation | Owner | "Accept all" (M1) |
| 2026-12-28 | D-18: no numeric performance gate yet; in M2 the benchmark runs in CI as a regression signal, and absolute gates follow a physical-device run ([benchmark results](../testing/benchmark-results.md)) | Owner | "Accept all" (M1) |
