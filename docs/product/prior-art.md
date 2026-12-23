# Prior art and positioning

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Method** | Official package pages, official documentation and the pub.dev API, read on the date above. Version numbers will drift. |

This survey answers one question for each project: **does it already do what
`sqlite_changefeed` proposes to do, and if so, where do they overlap?**

`sqlite_changefeed` proposes to be a **capture-only, backend-agnostic** layer:
it records every committed row change of an existing SQLite database in a
durable, ordered change log, using SQLite triggers, without replacing the
application's database package. It does not transport, merge or resolve
anything. What a consumer does with the log (send it to a REST API, a
WebSocket, a queue, or a sync engine) is the consumer's choice.

## 1. Summary

| Project | What it is | Capture mechanism | Requires a specific backend | Works with an existing sqflite app unchanged | Overlap with `sqlite_changefeed` |
|---|---|---|---|---|---|
| SQLite Sync (`sqlite_sync`, SQLite AI) | Native SQLite extension for local-first sync | Native C extension loaded into SQLite | Yes: a cloud sync service (exact backend list unverified, see 2.1) | No: depends on `package:sqlite3` | Partial: it captures changes as part of a full sync engine |
| PowerSync (`powersync`) | Sync engine with a client SDK | Client SDK manages its own schema and an upload queue (`ps_crud`) | Yes: PowerSync Service plus a source database | No: the app adopts PowerSync's schema and database | Partial: its upload queue is a change log scoped to PowerSync |
| Electric (`electricsql` Dart client) | Postgres read-path sync engine | Not applicable on the client today | Yes: Postgres + Electric | Not applicable | None today. The Dart client is discontinued. |
| Drift (`drift`) | Typed query layer, codegen, reactive streams | In-process notifications for writes made through Drift | No | No: the app must use Drift | Small: notifications are latest-state signals, not a durable log |
| `package:sqlite3` | FFI bindings to SQLite | Exposes SQLite's update hook as Dart streams | No | No: different database package | Small: update-hook signals are in-memory and incomplete by design |
| `sqlite_crdt` | CRDT layer over SQLite | Managed by the library (mechanism not confirmed) | No (bring your own transport) | No: writes go through its API | Partial: change tracking tied to its CRDT model |
| SQLite session extension | SQLite's own changeset recorder | Pre-update hook inside one connection | No | No: needs a SQLite build with the extension enabled | Partial: records changes, but per connection and not compiled into Android's system SQLite by default (assumption, see below) |

**Conclusion.** None of the surveyed projects offers a durable, ordered,
trigger-based change log that an **existing** sqflite (or other wrapper) app
can add without changing its database package or adopting a sync backend.
That gap is the product's reason to exist. Where a team already wants a full
managed sync engine, SQLite Sync or PowerSync is likely the better choice,
and the documentation should say so plainly.

## 2. Details

### 2.1 SQLite Sync (`sqlite_sync`) by SQLite AI

- **Facts (pub.dev, 2026-12-17):** version 1.2.4 published 2026-11-24,
  Apache-2.0, dependencies include `sqlite3 ^3.0.0`, `hooks` and
  `code_assets`. The package page describes it as "a multi-platform extension
  that brings a true local-first experience to your applications with minimal
  effort". Usage loads the extension with `sqlite3.loadSqliteSyncExtension()`
  and it offers a Drift integration that loads the extension when creating a
  `NativeDatabase`.
- **From SQLite AI's own README** (npm package `@sqliteai/sqlite-sync`
  0.8.55): "SQLite Sync uses advanced CRDT (Conflict-free Replicated Data
  Type) algorithms", "Devices can update data independently, even without a
  network connection", and it is used to "sync local SQLite databases with
  cloud storage".
- **Unverified:** the specific list of supported backends (reported earlier in
  this project as SQLite Cloud, PostgreSQL and Supabase). Neither page read on
  2026-12-17 listed them, so this document does not rely on that list.
- **Where it overlaps:** it detects local changes as part of synchronisation.
- **Where it differs:** it is a complete sync engine with a native extension
  and its own merge semantics. `sqlite_changefeed` deliberately excludes merge,
  transport and conflict resolution (see the charter's non-goals) and targets
  apps that stay on sqflite.
- **When to choose SQLite Sync instead:** the team wants an end-to-end managed
  sync with conflict-free merge and is willing to use `package:sqlite3` and
  load a native extension.

### 2.2 PowerSync (`powersync`)

- **Facts:** pub.dev version 2.6.5 (2026-12-08), described as "PowerSync Dart
  and Flutter SDK. Sync Postgres, MongoDB, MySQL or SQL Server with SQLite".
  PowerSync's client architecture documentation states that local mutations
  are "automatically placed into an upload queue by the Client SDK", that
  `ps_crud` is "a blocking FIFO queue", and that by default synced data lives
  in internal `ps_data__<table>` tables exposed to the app as views. The
  application implements `uploadData()` to send queued writes to its own
  backend API, and the client connects to a PowerSync Service instance.
- **Where it overlaps:** `ps_crud` is a local change log with
  upload/acknowledge semantics, which is close to what the change log in this
  project provides.
- **Where it differs:** it requires the PowerSync Service and its schema
  model. Its queue exists to serve PowerSync's sync, not as a general,
  backend-agnostic feed for an existing database.
- **When to choose PowerSync instead:** the team uses one of its supported
  source databases and wants a maintained, full sync service.

### 2.3 Electric (ElectricSQL)

- **Facts:** Electric's current README describes it as "a read-path sync
  engine for Postgres" using "Shapes". The unofficial Dart client
  `electricsql` (0.8.2, last published 2024-07-24) is marked discontinued on
  pub.dev and says it "can be considered deprecated", being based on the
  original TypeScript client (`v0.12.0-dev`).
- **Overlap:** none today for Flutter local writes.

### 2.4 Drift (`drift`)

- **Facts:** Drift's stream documentation says it reschedules stream queries
  "whenever an insert, an update, or a deletion is made through drift APIs",
  that "other uses of the database, e.g. a native SQLite client, will not
  trigger stream query updates", and that updates can be injected manually
  with `notifyUpdates`. It also exposes `tableUpdates` to listen to table-level
  update events.
- **Overlap:** reactive notification. **Difference:** Drift's events are
  in-memory, table-level, and limited to writes made through Drift. They are
  latest-state invalidation signals, not a durable mutation log. A Drift
  adapter for `sqlite_changefeed` (P1) would complement Drift, not compete with
  it.

### 2.5 `package:sqlite3` update streams

- **Facts:** `CommonDatabase.updates` is documented as an async stream that
  "will register an 'update hook' on the native database". The same
  documentation says "not every update to the database will be reported",
  naming internal system tables, `WITHOUT ROWID` tables and truncating deletes.
  Each `SqliteUpdate` carries only a kind, a table name and a `rowId`.
- **Difference:** in-memory, per connection, rowid-only, and incomplete by
  SQLite's own definition. This is why the design does not use the update hook
  as its capture mechanism (see [ADR-0002](../adr/0002-trigger-based-capture.md)).

### 2.6 `sqlite_crdt`

- **Facts:** version 3.0.4 (2025-10-27), Apache-2.0, described as a "Dart
  implementation of Conflict-free Replicated Data Types (CRDTs) using Sqlite";
  builds on `sql_crdt` and `sqflite_common`.
- **Difference:** the application adopts its CRDT data model and API. This
  survey did not confirm its internal capture mechanism.

### 2.7 SQLite session extension

- **Facts:** sqlite.org describes it as a way "to record changes to tables in
  an SQLite database, package those changes into a 'changeset' or 'patchset'".
  It "is disabled" by default and needs `-DSQLITE_ENABLE_SESSION
  -DSQLITE_ENABLE_PREUPDATE_HOOK`; it "only works with tables that have a
  declared PRIMARY KEY"; and "a single session object monitors changes made
  ... via a single sqlite3* database handle".
- **Difference:** per-connection, compile-time optional, and not something an
  app using the operating system's SQLite through sqflite can rely on.
  **Assumption (unverified):** Android's system SQLite is not built with the
  session extension enabled.

### 2.8 Other projects noted, not analysed in depth

- `brick_offline_first` (4.0.2): an offline-first repository framework that
  uses its own model layer over `sqflite_common`.
- `sqlite_async` (0.14.8): an asynchronous SQLite interface used by PowerSync;
  not a change-capture library.
- `floor` (1.5.0, last published 2024-05-08): an ORM over sqflite with reactive
  queries; relevant later as a possible adapter target.

## 3. Sources

- pub.dev package pages and API (`https://pub.dev/api/packages/<name>`) for
  `sqlite_sync`, `powersync`, `electricsql`, `drift`, `sqlite3`, `sqlite_crdt`,
  `brick_offline_first`, `sqlite_async`, `floor`, read 2026-12-17.
- SQLite AI README (npm `@sqliteai/sqlite-sync` 0.8.55): <https://app.unpkg.com/@sqliteai/sqlite-sync@0.8.55/files/README.md>
- PowerSync, "Client architecture": <https://docs.powersync.com/architecture/client-architecture>
- Electric README: <https://github.com/electric-sql/electric>
- Drift, "Stream queries": <https://drift.simonbinder.eu/dart_api/streams>
- `package:sqlite3`, `CommonDatabase.updates`: <https://pub.dev/documentation/sqlite3/latest/common/CommonDatabase/updates.html>
- SQLite, "Data Change Notification Callbacks": <https://www.sqlite.org/c3ref/update_hook.html>
- SQLite, "The Session Extension": <https://www.sqlite.org/sessionintro.html>
