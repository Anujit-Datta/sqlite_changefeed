# Adapter contract

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-019, FR-026 to FR-028, COMP-001 to COMP-011 |
| **Related** | [ADR-0006](../adr/0006-adapter-owns-connections-and-transactions.md), [ADR-0008](../adr/0008-connection-model.md) |

## 1. Purpose

An adapter connects the wrapper-independent core to one SQLite wrapper. Each
wrapper has its own connection, isolate and transaction model (for example,
sqflite warns "DON'T use the database object in a transaction" because it
"will deadlock"). The adapter hides those differences behind a small
interface, and the conformance suite proves it does so correctly.

## 2. Responsibilities

| The adapter must | The core must |
|---|---|
| Execute SQL on the **application's own** connection or connection pool | Never open a database file itself |
| Run a callback inside one write transaction and use the wrapper's transaction object correctly | Express every multi-statement change as one transaction callback |
| Apply per-connection settings the design needs (for example `recursive_triggers`) on every connection it controls, and report connections it cannot control | Treat per-connection settings as adapter facts, not assumptions |
| Report the SQLite version and detected features (JSON functions, etc.) | Generate SQL only for detected features |
| Provide a best-effort change signal stream | Treat the signal as a hint; the log is the source of truth |
| Pass the conformance suite | Keep the conformance suite wrapper-independent |

## 3. Interface (illustrative Dart, not final)

```dart
/// Implemented once per SQLite wrapper.
abstract interface class ChangefeedAdapter {
  /// Facts about the underlying SQLite library and connection.
  Future<SqliteEnvironment> environment();

  /// Runs [action] in a single write transaction on the app's connection.
  Future<T> writeTransaction<T>(Future<T> Function(SqlExecutor tx) action);

  /// Executor for reads outside a write transaction.
  SqlExecutor get reader;

  /// Best-effort signal that new events may exist (FR-019).
  Stream<void> get changeSignal;
}

abstract interface class SqlExecutor {
  Future<void> execute(String sql, [List<Object?> arguments]);
  Future<List<Map<String, Object?>>> select(String sql, [List<Object?> arguments]);
}

final class SqliteEnvironment {
  final String sqliteVersion;          // from sqlite_version()
  final bool hasJsonFunctions;         // detected, not assumed
  final bool recursiveTriggersEnabled; // on the connection(s) the adapter controls
  final String journalMode;            // from PRAGMA journal_mode
  // ...
}
```

## 4. sqflite adapter specifics (proposed)

| Topic | Proposal | Status |
|---|---|---|
| Attaching | `SqfliteChangefeed.attach(Database db, ...)` wraps the app's existing `Database` | Proposal |
| Transactions | Uses `db.transaction((txn) => ...)` and passes `txn` to the core | Based on sqflite docs |
| `onUpgrade` | Helper to run inside sqflite's migration callbacks, which sqflite documents as "already internally wrapped in a transaction" | Based on sqflite docs |
| `recursive_triggers` | Set in `onConfigure` (or right after open) | Whether this covers every native connection sqflite uses is unverified (Q-02) |
| Change signal | Emits after transactions run through the adapter; writes through other code are signalled only if the app opts in to periodic checks | Proposal |
| Desktop and tests | Same adapter works with `sqflite_common_ffi` | To verify in M1 |

## 5. Conformance suite

Every adapter runs the suite in its own test environment. The suite covers,
at least: capture of insert, update and delete; multi-row statements;
rollback and savepoint behaviour; REPLACE and UPSERT; composite keys;
`WITHOUT ROWID`; BLOB and large values; second-connection writes where the
wrapper allows a second connection; remote-apply suppression; install
idempotence and failure recovery; verification findings; reads, acknowledge
and compaction; sequence monotonicity after compaction.

An adapter may declare a capability as unsupported; the suite then asserts
that the adapter reports it, rather than skipping silently.
