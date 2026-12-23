# Repository audit (Stage 0)

| | |
|---|---|
| **Status** | Complete for M0 |
| **Date** | 2026-12-17 |
| **Repository** | `Anujit-Datta/sqlite_changefeed` (public, GitHub) |
| **Inspected by** | Coding agent, under the project charter |

## 1. Summary

The repository was created on 2026-12-17 and was **completely empty** at the
time of inspection: it had no commits, no branches and no default-branch
content. There is therefore no existing code, public API, compatibility
commitment, convention or user work that this milestone could overwrite or
conflict with. The project is a **greenfield** project.

## 2. Evidence

| Check | Result | Evidence |
|---|---|---|
| Repository metadata | Public, `default_branch: main`, `size: 0`, no license detected | GitHub REST `GET /repos/Anujit-Datta/sqlite_changefeed` |
| Contents of default branch | "This repository is empty." | GitHub REST `GET /repos/{owner}/{repo}/contents` returned HTTP 404 |
| Local clone | `No commits yet`, clean working tree | `git status` in a fresh clone |
| Branches | None on the remote | `git ls-remote origin` returned no refs |

The default branch named in the metadata (`main`) does not yet exist as a ref.
The specification-review PR targets `main` once the repository owner (or the
agent, with the owner's permission) creates its first commit.

## 3. Findings by charter checklist

| Charter item (Section 4, Stage 0) | Finding |
|---|---|
| Repository structure and package layout | None. Proposed in [ADR-0001](../adr/0001-package-naming-and-monorepo-layout.md). |
| Dart/Flutter SDK constraints | None. Proposed in [NFR-012](../requirements/non-functional-requirements.md#nfr-012-supported-sdk-floor). |
| Lint, formatting, testing, CI, release conventions | None. Proposed in [CONTRIBUTING.md](../../CONTRIBUTING.md) and [test strategy](../testing/test-strategy.md). |
| Dependencies and licenses | None. The project license was a decision request; the owner chose Apache-2.0 on 2026-12-23 (D-01 in the [decision log](decision-log.md)). |
| Existing code, tests, examples, documentation | None. |
| Git status and branch state | No commits; clean. |
| Empty, prototype or existing product | Empty. |
| Existing public APIs or compatibility commitments | None. |

## 4. Repository instructions and conflicts with the charter

No repository instructions exist (no `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`,
CODEOWNERS or branch-protection evidence visible to the agent). There is
therefore **no conflict** between repository policy and the charter.

The charter's provisional package name `sqlite_sync` cannot be used: it is
already published on pub.dev by SQLite AI. The owner chose
`sqlite_changefeed` instead. All documents in this PR use the new name.

## 5. External environment observed (2026-12-17)

These facts constrain the design. Versions were read from the pub.dev API and
the official Flutter release feed on the date above and will drift.

| Item | Observed |
|---|---|
| Flutter stable | 3.50.3 (bundles Dart 3.14.3) |
| Dart stable | 3.14.4 (2026-12-15) |
| `sqflite` | 2.4.7, Dart `^3.12.0`, Flutter `>=3.44.0`, BSD-2-Clause |
| `sqflite_common_ffi` | 2.4.8 |
| `sqlite3` | 3.9.3, Dart `>=3.10.0`, MIT; bundles SQLite through build hooks |
| `sqlite3_flutter_libs` | 0.6.0+eol ("Not used anymore, update to version 3.x of package:sqlite3") |
| `drift` | 2.36.0, Dart `>=3.10.0` |
| `sqlite_sync` (SQLite AI) | 1.2.4, depends on `sqlite3 ^3.0.0` |
| Name availability | `sqlite_changefeed`, `sqlite_changefeed_sqflite`, `sqlite_changefeed_cli`, `sqlite_changefeed_sqlite3`, `sqlite_changefeed_drift`, `sqlite_changefeed_builder`: all unpublished on pub.dev |

Name availability on pub.dev is not a trademark search. A trademark check is
listed as an open item in the [risk register](risk-register.md) (R-17).

## 6. Recommended repository settings (owner actions)

These are Category C actions in the charter. The agent cannot and will not
perform them.

1. Protect `main`: require a pull request, at least one approving review, and
   passing status checks once CI exists.
2. Enable GitHub private vulnerability reporting, which
   [SECURITY.md](../../SECURITY.md) relies on.
3. Add repository topics and a description once the name and license are final.
