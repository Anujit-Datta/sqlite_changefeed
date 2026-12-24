// E6: first benchmark slice (NFR-005, risk R-02).
//
// Cells: operation (insert, update, delete) x shape (1 row per transaction,
// N rows in one transaction) x payload policy (none = baseline, keys,
// after with quote() image, after with JSON image when JSON is available).
// Journal mode WAL. Method per docs/specs/performance-and-benchmarks.md:
// warm-up runs, then measured runs, fresh database file per run; policies
// are interleaved run by run so slow drift affects them equally.
//
// NON-PRODUCTION EXPERIMENT CODE. Numbers describe the machine they ran on.

import 'dart:io';

import 'package:sqflite_common/sqlite_api.dart';

import 'harness.dart';

const String _benchItemsDdl = 'CREATE TABLE items(id INTEGER PRIMARY KEY, '
    'name TEXT NOT NULL, qty INTEGER NOT NULL, price REAL NOT NULL)';

const List<String> _cols = ['id', 'name', 'qty', 'price'];

String _quoteImage(String rec) =>
    _cols.map((c) => 'quote($rec."$c")').join(" || ',' || ");
String _jsonImage(String rec) =>
    "json_object('id', $rec.id, 'name', $rec.name, 'qty', $rec.qty, 'price', $rec.price)";

/// Installs the triggers for [policy]. `after` policies record the
/// after-image for INSERT and UPDATE and keys only for DELETE.
Future<void> _installPolicy(DatabaseExecutor db, String policy) async {
  if (policy == 'none') return;
  if (policy == 'after_shadow') {
    // Native-value after-image in a typeless shadow table (ADR-0012 candidate).
    await db.execute('CREATE TABLE _cf_img_items(seq INTEGER PRIMARY KEY, id, name, qty, price)');
    for (final (suffix, ev, op) in [('ai', 'INSERT', 'I'), ('au', 'UPDATE', 'U')]) {
      await db.execute('CREATE TRIGGER "_cf_items_$suffix" AFTER $ev ON items BEGIN '
          "INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items', '$op', quote(NEW.id)); "
          'INSERT INTO _cf_img_items VALUES (last_insert_rowid(), NEW.id, NEW.name, NEW.qty, NEW.price); END');
    }
    await db.execute('CREATE TRIGGER "_cf_items_ad" AFTER DELETE ON items BEGIN '
        "INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items', 'D', quote(OLD.id)); END");
    return;
  }
  String? image(String rec) => switch (policy) {
        'keys' => null,
        'after_quote' => _quoteImage(rec),
        'after_json' => _jsonImage(rec),
        _ => throw ArgumentError(policy),
      };
  final ni = image('NEW');
  final nc = ni == null ? '' : ', new_row';
  final nv = ni == null ? '' : ', $ni';
  await db.execute('CREATE TRIGGER "_cf_items_ai" AFTER INSERT ON items BEGIN '
      "INSERT INTO _cf_changes(tbl, op, pk$nc) VALUES ('items', 'I', quote(NEW.id)$nv); END");
  await db.execute('CREATE TRIGGER "_cf_items_au" AFTER UPDATE ON items BEGIN '
      "INSERT INTO _cf_changes(tbl, op, pk$nc) VALUES ('items', 'U', quote(NEW.id)$nv); END");
  await db.execute('CREATE TRIGGER "_cf_items_ad" AFTER DELETE ON items BEGIN '
      "INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items', 'D', quote(OLD.id)); END");
}

void _stmt(Batch exec, String op, int k) {
  switch (op) {
    case 'insert':
      exec.rawInsert('INSERT INTO items(id, name, qty, price) VALUES (?, ?, ?, ?)',
          [k, 'item $k', k, k * 1.25]);
    case 'update':
      exec.rawUpdate('UPDATE items SET qty = qty + 1, name = ? WHERE id = ?', ['renamed $k', k]);
    case 'delete':
      exec.rawDelete('DELETE FROM items WHERE id = ?', [k]);
  }
}

Future<void> _stmtAwait(Database db, String op, int k) async {
  switch (op) {
    case 'insert':
      await db.rawInsert('INSERT INTO items(id, name, qty, price) VALUES (?, ?, ?, ?)',
          [k, 'item $k', k, k * 1.25]);
    case 'update':
      await db.rawUpdate('UPDATE items SET qty = qty + 1, name = ? WHERE id = ?', ['renamed $k', k]);
    case 'delete':
      await db.rawDelete('DELETE FROM items WHERE id = ?', [k]);
  }
}

int _pct(List<int> sorted, double q) =>
    sorted[((sorted.length - 1) * q).round()];

Map<String, Object?> _stats(List<int> xs) {
  final s = List.of(xs)..sort();
  return {
    'median': _pct(s, 0.5),
    'p25': _pct(s, 0.25),
    'p75': _pct(s, 0.75),
    'p95': _pct(s, 0.95),
    'min': s.first,
    'max': s.last,
    'n': s.length,
  };
}

int _fileLen(String path) {
  final f = File(path);
  return f.existsSync() ? f.lengthSync() : 0;
}

Future<Recorder> runBenchSuite(ProbeContext ctx) async {
  final r = Recorder('bench');
  final warmup = ctx.intOption('BENCH_WARMUP', 5);
  final runs = ctx.intOption('BENCH_RUNS', 20);
  final bulkRows = ctx.intOption('BENCH_BULK', 10000);
  final singleTxns = ctx.intOption('BENCH_SINGLE_TXNS', 100);

  final probeDb = await ctx.fresh('bench_probe');
  final jsonOk = await outcome(() => scalar(probeDb, "SELECT json_object('a', 1)"));
  await probeDb.close();
  final policies = [
    'none',
    'keys',
    'after_quote',
    if (jsonOk is String && !jsonOk.startsWith('error')) 'after_json',
    'after_shadow',
  ];

  await r.probe('B00', 'Benchmark configuration', 'docs/specs/performance-and-benchmarks.md',
      () async => {
            'warmup_runs': warmup,
            'measured_runs': runs,
            'bulk_rows_per_transaction': bulkRows,
            'single_row_transactions_per_run': singleTxns,
            'policies': policies,
            'journal_mode': 'wal',
            'synchronous': 'platform default (recorded in environment)',
            'order': 'policies interleaved within each run index; the order rotates by one '
                'position per run so no policy always runs first',
          });

  for (final shape in ['bulk', 'single']) {
    for (final op in ['insert', 'update', 'delete']) {
      final id = 'B-$op-$shape';
      await r.probe(id, '$op, ${shape == 'bulk' ? '$bulkRows rows in one transaction' : '1 row per transaction ($singleTxns transactions per run)'}, WAL',
          'NFR-005', () async {
        final n = shape == 'bulk' ? bulkRows : singleTxns;
        final elapsed = {for (final p in policies) p: <int>[]};
        final p50 = {for (final p in policies) p: <int>[]};
        final p95 = {for (final p in policies) p: <int>[]};
        final bytes = <String, Object?>{};
        Object? synchronousInWal;
        for (var run = 0; run < warmup + runs; run++) {
          final order = [
            for (var i = 0; i < policies.length; i++) policies[(i + run) % policies.length]
          ];
          for (final policy in order) {
            final name = 'bench_${op}_${shape}_$policy';
            final db = await ctx.fresh(name);
            final path = await ctx.pathFor(name);
            await db.rawQuery("PRAGMA journal_mode = 'wal'");
            synchronousInWal ??= await pragma(db, 'synchronous');
            await db.execute(changeLogDdl);
            await db.execute(_benchItemsDdl);
            if (op != 'insert') {
              await db.transaction((txn) async {
                final b = txn.batch();
                for (var k = 0; k < n; k++) {
                  _stmt(b, 'insert', k);
                }
                await b.commit(noResult: true);
              });
            }
            await _installPolicy(db, policy);
            await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
            final walBefore = _fileLen('$path-wal');
            final sw = Stopwatch()..start();
            if (shape == 'bulk') {
              await db.transaction((txn) async {
                final b = txn.batch();
                for (var k = 0; k < n; k++) {
                  _stmt(b, op, k);
                }
                await b.commit(noResult: true);
              });
              sw.stop();
              if (run >= warmup) elapsed[policy]!.add(sw.elapsedMicroseconds);
            } else {
              final lat = <int>[];
              for (var k = 0; k < n; k++) {
                final t = Stopwatch()..start();
                await _stmtAwait(db, op, k);
                lat.add(t.elapsedMicroseconds);
              }
              sw.stop();
              if (run >= warmup) {
                elapsed[policy]!.add(sw.elapsedMicroseconds);
                final s = List.of(lat)..sort();
                p50[policy]!.add(_pct(s, 0.5));
                p95[policy]!.add(_pct(s, 0.95));
              }
            }
            if (run == warmup) {
              final ev = (await db.rawQuery('SELECT count(*) AS c, '
                      'sum(length(CAST(pk AS BLOB))) AS pk_bytes, '
                      "sum(length(CAST(coalesce(new_row, '') AS BLOB))) AS row_bytes "
                      'FROM _cf_changes'))
                  .first;
              bytes[policy] = {
                'events': ev['c'],
                'pk_bytes': ev['pk_bytes'],
                'row_bytes': ev['row_bytes'],
                'wal_growth_bytes': _fileLen('$path-wal') - walBefore,
              };
            }
            await db.close();
          }
        }
        return {
          'rows_per_run': n,
          'synchronous_in_wal': synchronousInWal,
          'elapsed_us': {for (final p in policies) p: _stats(elapsed[p]!)},
          'raw_elapsed_us': elapsed,
          if (shape == 'single') 'per_transaction_p50_us': {for (final p in policies) p: _stats(p50[p]!)},
          if (shape == 'single') 'per_transaction_p95_us': {for (final p in policies) p: _stats(p95[p]!)},
          'bytes_first_measured_run': bytes,
        };
      });
    }
  }
  return r;
}
