# Dart API design

| | |
|---|---|
| **Status** | Direction approved (2026-12-23, decision D-13). Illustrative; no public API is committed until M2 review. |
| **Date** | 2026-12-17 |
| **Requirements** | FR-011, FR-016 to FR-024, FR-026, NFR-009 |

## 1. Design goals

1. Two calls to start: attach to an existing database, make sure capture is
   installed.
2. No change to how the app writes data.
3. Explicit, typed results; no silent fallbacks.
4. Async by default, matching sqflite and Drift.

## 2. Existing-app flow (sqflite)

```dart
import 'package:sqflite/sqflite.dart';
import 'package:sqlite_changefeed_sqflite/sqlite_changefeed_sqflite.dart';

final db = await openDatabase(path, version: 3, onUpgrade: _upgrade);

final feed = await SqfliteChangefeed.attach(db, config: changefeedConfig);

// Installs or upgrades triggers if needed; returns what it found and did.
final InstallReport report = await feed.ensureInstalled();

// The app keeps writing exactly as before:
await db.insert('sales', {'total': 1200, 'note': 'counter 2'});
```

## 3. Consuming

```dart
final cursor = await feed.cursor('uploader');          // last acknowledged sequence
final ChangePage page = await feed.read(after: cursor, limit: 200);

for (final ChangeEvent e in page.events) {
  // e.sequence, e.table, e.operation, e.key, e.newValues, e.oldValues
}

await uploadToMyBackend(page.events.map((e) => e.toJson()).toList());
await feed.acknowledge('uploader', upTo: page.lastSequence);
await feed.compact();   // deletes events acknowledged by every registered consumer
```

Compaction deletes an event only when **every** registered consumer has
acknowledged it, so two consumers (for example uploader and audit) cannot
delete each other's pending events.

## 4. Applying remote changes

```dart
await feed.applyRemote((txn) async {
  await txn.update('sales', {'status': 'refunded'}, where: 'id = ?', whereArgs: [981]);
});
```

`applyRemote` opens a write transaction, sets suppression, runs the callback,
clears suppression, and commits (FR-024).

## 5. Signals and diagnostics

```dart
feed.changeSignal.listen((_) => scheduleUpload());   // best effort (FR-019)
final VerificationReport v = await feed.verify();      // read-only (FR-021)
if (!v.isHealthy) log(v.summary);                      // no row values (SEC-003)
```

## 6. Core types (sketch)

```dart
enum ChangeOperation { insert, update, delete }

final class ChangeEvent {
  final int sequence;
  final String table;
  final ChangeOperation operation;
  final List<Object?> key;
  final List<Object?>? previousKey;
  final Map<String, Object?>? newValues;
  final Map<String, Object?>? oldValues;
  final int formatVersion;
  Map<String, Object?> toJson();
}

enum PayloadPolicy { keys, after, full }
```

## 7. Naming and style

- Follow Effective Dart. Public types are `final class` or `interface class`
  where extension is not intended.
- Errors are typed exceptions ([error model](error-model.md)); no
  `bool`-returning failure APIs.
- No global singletons; everything hangs off the `Changefeed` instance.

## 8. Open questions

| ID | Question |
|---|---|
| Q-09 | Should `compact()` run automatically after `acknowledge`? Proposal: no; explicit is easier to reason about and test. |
| Q-10 | Should events be exposed as a `Stream<ChangeEvent>` in addition to paged reads? Proposal: later, built on paged reads. |
