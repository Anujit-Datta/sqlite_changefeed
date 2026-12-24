// Shared helpers for the M1 probes.
//
// NON-PRODUCTION EXPERIMENT CODE. Nothing here is a reference implementation
// of sqlite_changefeed; it exists only to gather evidence for milestone M1.

import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';

/// One recorded observation. Probes record what they observe; they do not
/// decide pass or fail. Interpretation happens in the docs that cite them.
class Observation {
  Observation(this.id, this.question, this.reference, this.observed,
      this.error, this.elapsedMs);

  final String id;
  final String question;
  final String reference;
  final Object? observed;
  final String? error;
  final int elapsedMs;

  Map<String, Object?> toJson() => {
        'id': id,
        'question': question,
        'reference': reference,
        'observed': observed,
        if (error != null) 'error': error,
        'elapsed_ms': elapsedMs,
      };
}

/// Collects observations for one suite.
class Recorder {
  Recorder(this.suite);

  final String suite;
  final List<Observation> observations = [];

  /// Runs [body] and records its return value as the observation. An
  /// exception is recorded as the observation's error, never rethrown, so
  /// one failing probe cannot hide the others.
  Future<void> probe(String id, String question, String reference,
      Future<Object?> Function() body) async {
    final sw = Stopwatch()..start();
    Object? observed;
    String? error;
    try {
      observed = await body();
    } catch (e) {
      error = describeError(e);
    }
    sw.stop();
    observations.add(
        Observation(id, question, reference, observed, error, sw.elapsedMilliseconds));
    // A single line per probe keeps device logs readable in CI.
    // ignore: avoid_print
    print('[m1][$suite][$id] ${error ?? 'ok'}');
  }

  Map<String, Object?> toJson() => {
        'suite': suite,
        'observations': [for (final o in observations) o.toJson()],
      };
}

/// Error text without stack traces, trimmed to keep results readable.
String describeError(Object e) {
  final s = e.toString().replaceAll('\n', ' ');
  return s.length > 600 ? '${s.substring(0, 600)}...' : s;
}

/// Runs [body] and returns either its value or `'error: <message>'`.
/// Used where a probe compares several outcomes inside one observation.
Future<Object?> outcome(Future<Object?> Function() body) async {
  try {
    return await body();
  } catch (e) {
    return 'error: ${describeError(e)}';
  }
}

/// Context passed to every suite.
/// Builds adapter-specific open options, for probes that need an option
/// only one adapter has (for example sqflite's Android-managed WAL).
typedef OpenOptionsBuilder = OpenDatabaseOptions Function(
    {OnDatabaseConfigureFn? onConfigure, bool singleInstance});

class ProbeContext {
  ProbeContext(this.factory, {this.options = const {}, this.androidWalOptions});

  final DatabaseFactory factory;

  /// Open options with sqflite's `androidWalEnabled: true`; null where the
  /// adapter or platform has no such option.
  final OpenOptionsBuilder? androidWalOptions;

  /// Suite options, from `--dart-define` values or the host test.
  final Map<String, String> options;

  int intOption(String name, int fallback) =>
      int.tryParse(options[name] ?? '') ?? fallback;

  /// Path for a probe database inside the factory's database directory.
  Future<String> pathFor(String name) async =>
      p.join(await factory.getDatabasesPath(), 'm1_$name.db');

  /// Deletes any previous file and opens a fresh database.
  Future<Database> fresh(String name,
      {bool singleInstance = true,
      OnDatabaseConfigureFn? onConfigure}) async {
    final path = await pathFor(name);
    await factory.deleteDatabase(path);
    return factory.openDatabase(path,
        options: OpenDatabaseOptions(
            singleInstance: singleInstance, onConfigure: onConfigure));
  }

  /// Opens an existing probe database (for example a second connection).
  Future<Database> reopen(String name,
      {bool singleInstance = false,
      OnDatabaseConfigureFn? onConfigure}) async {
    return factory.openDatabase(await pathFor(name),
        options: OpenDatabaseOptions(
            singleInstance: singleInstance, onConfigure: onConfigure));
  }
}

/// First column of the first row, or null.
Future<Object?> scalar(DatabaseExecutor db, String sql,
    [List<Object?>? args]) async {
  final rows = await db.rawQuery(sql, args);
  if (rows.isEmpty) return null;
  return rows.first.values.first;
}

/// Reads a PRAGMA value. PRAGMAs always go through rawQuery, because some
/// platforms reject row-returning statements sent through execute.
Future<Object?> pragma(DatabaseExecutor db, String name) =>
    scalar(db, 'PRAGMA $name');

/// Sets a PRAGMA and returns the value read back afterwards.
Future<Object?> setPragma(DatabaseExecutor db, String name, Object value) async {
  await db.rawQuery('PRAGMA $name = $value');
  return pragma(db, name);
}

/// Change log used by the probes. It mirrors the planned `_cf_changes`
/// layout closely enough for behaviour tests, without being that layout.
const String changeLogDdl = '''
CREATE TABLE IF NOT EXISTS _cf_changes (
  seq     INTEGER PRIMARY KEY AUTOINCREMENT,
  tbl     TEXT    NOT NULL,
  op      TEXT    NOT NULL CHECK (op IN ('I','U','D')),
  pk      TEXT    NOT NULL,
  new_row TEXT,
  old_row TEXT,
  tx_id   INTEGER
)''';

/// The probe table used by most suites.
const String itemsDdl =
    'CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, '
    'qty INTEGER NOT NULL DEFAULT 0)';

/// Installs capture triggers on [table]. Keys and row images use `quote()`
/// so the behaviour probes do not depend on JSON support, which is itself
/// under test (Q-01). [when] is an optional trigger WHEN clause.
Future<void> installTriggers(DatabaseExecutor db,
    {String table = 'items',
    List<String> keyCols = const ['id'],
    List<String> cols = const ['id', 'name', 'qty'],
    String? when,
    String extraCols = '',
    String extraVals = ''}) async {
  String key(String rec) => keyCols.map((c) => 'quote($rec."$c")').join(" || ',' || ");
  String row(String rec) => cols.map((c) => 'quote($rec."$c")').join(" || ',' || ");
  final w = when == null ? '' : 'WHEN $when';
  await db.execute('''
CREATE TRIGGER "_cf_${table}_ai" AFTER INSERT ON "$table" $w BEGIN
  INSERT INTO _cf_changes(tbl, op, pk, new_row$extraCols)
  VALUES ('$table', 'I', ${key('NEW')}, ${row('NEW')}$extraVals);
END''');
  await db.execute('''
CREATE TRIGGER "_cf_${table}_au" AFTER UPDATE ON "$table" $w BEGIN
  INSERT INTO _cf_changes(tbl, op, pk, new_row, old_row$extraCols)
  VALUES ('$table', 'U', ${key('NEW')}, ${row('NEW')}, ${row('OLD')}$extraVals);
END''');
  await db.execute('''
CREATE TRIGGER "_cf_${table}_ad" AFTER DELETE ON "$table" $w BEGIN
  INSERT INTO _cf_changes(tbl, op, pk, old_row$extraCols)
  VALUES ('$table', 'D', ${key('OLD')}, ${row('OLD')}$extraVals);
END''');
}

/// Creates the change log, the items table and its triggers.
Future<Database> freshItemsDb(ProbeContext ctx, String name,
    {bool singleInstance = true, OnDatabaseConfigureFn? onConfigure}) async {
  final db = await ctx.fresh(name,
      singleInstance: singleInstance, onConfigure: onConfigure);
  await db.execute(changeLogDdl);
  await db.execute(itemsDdl);
  await installTriggers(db);
  return db;
}

/// Events as compact lists `[tbl, op, pk]`, in sequence order.
Future<List<List<Object?>>> events(DatabaseExecutor db) async {
  final rows =
      await db.rawQuery('SELECT tbl, op, pk FROM _cf_changes ORDER BY seq');
  return [for (final r in rows) [r['tbl'], r['op'], r['pk']]];
}

/// Event operations only, for example `['I', 'U', 'D']`.
Future<List<Object?>> ops(DatabaseExecutor db) async =>
    [for (final e in await events(db)) e[1]];

/// Throws to roll a sqflite transaction back.
class IntentionalRollback implements Exception {
  @override
  String toString() => 'IntentionalRollback';
}
