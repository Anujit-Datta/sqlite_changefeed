# CLI and codebase inspection

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-030 to FR-037, NFR-008, SEC-001, SEC-007, SEC-008 |
| **Related** | [ADR-0009](../adr/0009-cli-implementation-and-protocol.md) |

## 1. Distribution

A standalone Dart executable in the package `sqlite_changefeed_cli`, run with
`dart run sqlite_changefeed_cli:changefeed <command>` from a project that
depends on it, or globally with `dart pub global activate`. The executable
name `changefeed` is a proposal. The CLI does not extend the `flutter` tool.

## 2. Commands

| Command | Writes? | Purpose |
|---|---|---|
| `inspect [--json]` | No | Detect SQLite packages, versions, database opening code, migrations; report evidence and confidence |
| `init --dry-run [--json]` | No | Produce the integration plan and unresolved questions |
| `init --apply [--answers file] [--yes]` | Yes, after consent | Apply exactly the planned changes; back up changed files |
| `doctor [--db path] [--json]` | No | Check configuration, code integration and, given a database file, installed triggers |
| `status --db path [--json]` | No | Log size, oldest unacknowledged event, consumer cursors |
| `configure [--json]` | Only with `--apply` | Change monitored tables or policies through the same plan/apply flow |
| `uninstall --dry-run` / `--apply` | Yes, after consent | Remove what `init` added (P1) |

`doctor --db` and `status --db` open a database **file copy** read-only. They
are intended for fixture databases in CI and for copies pulled from a device;
they never modify the file.

## 3. Detection (inspect)

| Signal | Source | Confidence when found |
|---|---|---|
| Wrapper dependency and resolved version | `pubspec.yaml`, `pubspec.lock` | High |
| sqflite opening code | Calls to `openDatabase(`, `databaseFactory.openDatabase(` | Medium (static) |
| sqflite migrations | Named arguments `onCreate`, `onUpgrade`, `onDowngrade`, `version` | Medium |
| Drift database | Classes annotated `@DriftDatabase`, `NativeDatabase`, `driftDatabase(` | Medium |
| `package:sqlite3` | `sqlite3.open(` and related calls | Medium |
| Multiple databases | More than one distinct opening site or path expression | Low to medium |
| Database path | String literals passed to opening calls | Low (paths are often computed at runtime) |

Parsing uses the Dart analyzer's syntax tree (`package:analyzer`) rather than
regular expressions, so that comments and strings do not cause false matches.
Adding `package:analyzer` as a CLI dependency was accepted in owner decision D-02 (2026-12-23).

Every finding includes: kind, file, line, evidence text **summary** (not the
source line, SEC-008), confidence (`high`, `medium`, `low`), and status
(`detected`, `inferred`, `configured`, `unknown`).

Static analysis cannot prove runtime behaviour (risk R-12). When detection is
incomplete, the plan says so and offers the manual route: add the adapter call
by hand and write the configuration file directly.

## 4. Questions protocol

When the CLI cannot decide something safely, it asks a question:

```json
{
  "id": "Q_TABLES",
  "prompt": "Which tables should be monitored?",
  "kind": "multi_select",
  "allowed": ["sales", "sale_items", "customers"],
  "default": null,
  "safety_critical": true
}
```

- Interactive mode prompts on a terminal.
- With `--json`, the CLI never prompts; it returns `status: "needs_answers"`
  and the list of questions, and exits with the documented code.
- Answers are supplied with `--answers answers.json` (`{"Q_TABLES": ["sales"]}`).
- `--yes` accepts **only** questions whose default is non-null and that are
  not safety-critical.

## 5. Plan and apply

A plan lists every intended change: files to create or modify (with unified
diffs), configuration content, and the database changes the adapter will make
at runtime. Apply:

1. Verifies that every file still has the checksum recorded in the plan.
2. Writes a backup of each modified file under
   `.dart_tool/sqlite_changefeed/backups/<timestamp>/`.
3. Applies changes; on any failure, restores backups and reports a typed
   error.
4. Never edits a file the plan did not list.

## 6. JSON output envelope

```json
{
  "schema": "sqlite_changefeed.cli/1",
  "command": "inspect",
  "status": "ok",
  "findings": [],
  "questions": [],
  "plan": null,
  "errors": []
}
```

The envelope is versioned (`/1`); breaking changes increment it (FR-031).
JSON Schemas for each version are published in the CLI package.
