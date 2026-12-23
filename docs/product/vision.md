# Product vision

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Product name** | SQLite change feed (`sqlite_changefeed`) |

## 1. One sentence

> **Make an existing SQLite database observable: record every committed row
> change in a durable, ordered change feed, without rewriting the app's data
> layer.**

## 2. The problem

Flutter teams that build offline-capable apps (point-of-sale, field service,
inventory, logistics) usually start with a plain SQLite database through
`sqflite`. When they later need to send local changes to a server, they face
three unattractive options:

1. **Hand-written change tracking.** Every repository method also writes to an
   "outbox" table. This is easy to get wrong: a missed call site, a raw SQL
   statement, a migration or a second database helper silently loses changes.
2. **Adopt a sync platform.** Products such as SQLite Sync or PowerSync solve
   synchronisation end to end, but require their own database package,
   schema model or backend service (see [prior art](prior-art.md)).
3. **Poll and diff.** Compare tables periodically. This is slow, cannot see
   deletes cleanly and misses intermediate states.

There is no small, well-tested building block that sits *underneath* an
existing app and answers: **"what changed, in what order, since I last
looked?"**

## 3. The product

`sqlite_changefeed` installs namespaced SQLite triggers on the tables an app
chooses to monitor. Each committed INSERT, UPDATE or DELETE writes a change
event into an internal change-log table **in the same transaction** as the
original write. Consumers read events in order, process them (for example,
upload them), and acknowledge them so the log can be compacted.

Because capture happens inside SQLite, it observes writes made through any
code path that reaches the database file, including raw SQL, other helpers
and other connections, as long as the triggers are installed (evidence:
probe P08 in [`experiments/m0-trigger-probe/RESULTS.md`](../../experiments/m0-trigger-probe/RESULTS.md)).

The product has two adoption paths:

1. **Existing apps (primary).** A command-line tool inspects a Flutter
   project, detects its SQLite package and database setup, proposes an
   integration plan, asks only what it cannot determine, and applies changes
   only with explicit consent.
2. **New apps (later, optional).** A Dart-first schema and query API that
   participates in change capture automatically. This is deferred until the
   core is proven ([ADR-0010](../adr/0010-new-app-api-separate-and-deferred.md)).

## 4. What it is not

These are the charter's non-goals, restated for this product:

- Not a sync engine. It does not transport, merge or resolve conflicts.
- Not a hosted service, and it never sends data anywhere.
- Not an ORM and not a Drift replacement.
- Not a claim that every write is captured in every configuration. Known gaps
  are documented and surfaced by diagnostics
  ([FR-013](../requirements/functional-requirements.md#fr-013-replace-conflict-deletions)
  is an example).
- Not a tool that silently edits application code or schemas.

## 5. Positioning: when to choose what

| If you need... | Consider |
|---|---|
| A durable, ordered log of local changes for an **existing** sqflite app, sent to **your own** backend | `sqlite_changefeed` |
| End-to-end managed sync with conflict-free merge, and you can adopt `package:sqlite3` and a native extension | SQLite Sync |
| A managed sync service with Postgres, MongoDB, MySQL or SQL Server as the source of truth | PowerSync |
| Reactive UI updates for writes made through Drift | Drift's stream queries |

`sqlite_changefeed` aims to be the honest, minimal layer for teams that want to
keep their database package and own their backend.

## 6. Intended users

Described in [personas and use cases](personas-and-use-cases.md):

- Flutter developers maintaining an app that already uses SQLite.
- Teams building offline-capable mobile, desktop and point-of-sale apps.
- Developers starting new Flutter projects (later, through the optional API).
- Coding agents and CI systems that need deterministic inspection and
  machine-readable output.

## 7. Principles

1. **Capture at the SQLite layer** with triggers, not by intercepting Dart
   calls ([ADR-0002](../adr/0002-trigger-based-capture.md)).
2. **Keep the app's database package.** Adapters integrate with sqflite first.
3. **Atomic by construction.** The change event commits or rolls back with the
   write (probes P02, P03).
4. **No silent loss.** Unsupported tables and known gaps are reported, never
   ignored.
5. **Backend independence.** Events are plain data with a versioned schema.
6. **Safe setup.** Inspection is read-only; applying changes needs consent.
7. **Evidence over claims.** Compatibility and performance are stated only
   with tests or benchmarks behind them.
8. **Human control.** Maintainers merge and release; agents propose.

## 8. What success looks like

The charter's Section 17 defines project success. For the first public
release, success means a developer can add `sqlite_changefeed` to an existing
sqflite app on Android and iOS, confirm with one diagnostic command that every
chosen table is monitored, and read committed changes in order, with
documented and tested limits.
