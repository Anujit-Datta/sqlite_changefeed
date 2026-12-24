// E7: transaction grouping candidate (FR-025, risk R-11, question Q-05).
//
// SQLite exposes no transaction identifier to SQL. Candidate under test: the
// adapter's transaction wrapper sets `_cf_context.tx` to a fresh number at
// the start of each write transaction it runs and back to NULL before commit;
// capture triggers copy `tx` into `_cf_changes.tx_id`. Writes made by other
// code therefore carry NULL.
//
// NON-PRODUCTION EXPERIMENT CODE.

import 'package:sqflite_common/sqlite_api.dart';

import 'harness.dart';
import 'suite_suppression.dart' show contextDdl;

const String _txVal = ', (SELECT tx FROM _cf_context WHERE id = 1)';

Future<Database> freshGroupingDb(ProbeContext ctx, String name,
    {bool singleInstance = true}) async {
  final db = await ctx.fresh(name, singleInstance: singleInstance);
  await db.execute(changeLogDdl);
  await db.execute(itemsDdl);
  await db.execute('CREATE TABLE notes(id INTEGER PRIMARY KEY, body TEXT)');
  await db.execute(contextDdl);
  await db.execute('INSERT INTO _cf_context(id) VALUES (1)');
  await installTriggers(db, extraCols: ', tx_id', extraVals: _txVal);
  await installTriggers(db,
      table: 'notes', cols: ['id', 'body'], extraCols: ', tx_id', extraVals: _txVal);
  return db;
}

/// The candidate adapter wrapper.
Future<T> groupedTransaction<T>(
    Database db, Future<T> Function(Transaction txn) body) {
  return db.transaction((txn) async {
    // In an UPDATE, right-hand sides see the old row: tx = old tx_next + 1.
    await txn.execute(
        'UPDATE _cf_context SET tx_next = tx_next + 1, tx = tx_next + 1 WHERE id = 1');
    final result = await body(txn);
    await txn.execute('UPDATE _cf_context SET tx = NULL WHERE id = 1');
    return result;
  });
}

Future<List<List<Object?>>> groupedEvents(DatabaseExecutor db) async {
  final rows =
      await db.rawQuery('SELECT tbl, op, pk, tx_id FROM _cf_changes ORDER BY seq');
  return [for (final r in rows) [r['tbl'], r['op'], r['pk'], r['tx_id']]];
}

Future<Recorder> runGroupingSuite(ProbeContext ctx) async {
  final r = Recorder('grouping');

  await r.probe('G01', 'Two wrapped transactions across two tables, plus one unwrapped autocommit write',
      'FR-025; Q-05', () async {
    final db = await freshGroupingDb(ctx, 'g01');
    await groupedTransaction(db, (txn) async {
      await txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
      await txn.execute("INSERT INTO notes(id, body) VALUES (1, 'n')");
      await txn.execute('UPDATE items SET qty = 2 WHERE id = 1');
    });
    await db.execute("INSERT INTO items(id, name) VALUES (2, 'unwrapped')");
    await groupedTransaction(db, (txn) async {
      await txn.execute('DELETE FROM items WHERE id = 2');
      await txn.execute("UPDATE notes SET body = 'm' WHERE id = 1");
    });
    final e = await groupedEvents(db);
    await db.close();
    return e;
  });

  await r.probe('G02', 'A rolled-back wrapped transaction: are the counter and the log consistent afterwards?',
      'sqlite.org/lang_transaction.html', () async {
    final db = await freshGroupingDb(ctx, 'g02');
    await groupedTransaction(db, (txn) => txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')"));
    final rb = await outcome(() => groupedTransaction(db, (txn) async {
          await txn.execute("INSERT INTO items(id, name) VALUES (2, 'b')");
          throw IntentionalRollback();
        }));
    await groupedTransaction(db, (txn) => txn.execute("INSERT INTO items(id, name) VALUES (3, 'c')"));
    final out = {
      'rolled_back': rb,
      'events': await groupedEvents(db),
      'context': (await db.rawQuery('SELECT tx, tx_next FROM _cf_context')).first,
    };
    await db.close();
    return out;
  });

  await r.probe('G03', 'A savepoint rolled back inside a wrapped transaction keeps the outer group id',
      'sqlite.org/lang_savepoint.html', () async {
    final db = await freshGroupingDb(ctx, 'g03');
    await groupedTransaction(db, (txn) async {
      await txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
      await txn.execute('SAVEPOINT sp');
      await txn.execute("INSERT INTO items(id, name) VALUES (2, 'b')");
      await txn.execute('ROLLBACK TO sp');
      await txn.execute('RELEASE sp');
      await txn.execute("INSERT INTO items(id, name) VALUES (3, 'c')");
    });
    final e = await groupedEvents(db);
    await db.close();
    return e;
  });

  await r.probe('G04', 'A write on a second connection right after a wrapped transaction gets NULL',
      'FR-025', () async {
    final db = await freshGroupingDb(ctx, 'g04', singleInstance: false);
    await groupedTransaction(db, (txn) => txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')"));
    final other = await ctx.reopen('g04');
    await other.execute("INSERT INTO items(id, name) VALUES (2, 'other-connection')");
    await other.close();
    final e = await groupedEvents(db);
    await db.close();
    return e;
  });

  await r.probe('G05', 'Fault injection: the wrapper commits without clearing tx. Which group do later unwrapped writes get?',
      'risk R-11', () async {
    final db = await freshGroupingDb(ctx, 'g05');
    await db.transaction((txn) async {
      await txn.execute(
          'UPDATE _cf_context SET tx_next = tx_next + 1, tx = tx_next + 1 WHERE id = 1');
      await txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
    });
    await db.execute("INSERT INTO items(id, name) VALUES (2, 'unwrapped')");
    final e = await groupedEvents(db);
    await db.close();
    return e;
  });

  await r.probe('G06', 'Indicative cost of the tx subquery: 5,000 inserts in one transaction, median of 7 runs',
      'NFR-005 (indicative only; benchmarks are in E6)', () async {
    Future<int> run(bool withTx, int i) async {
      final db = await ctx.fresh('g06_${withTx}_$i');
      await db.execute(changeLogDdl);
      await db.execute(itemsDdl);
      await db.execute(contextDdl);
      await db.execute('INSERT INTO _cf_context(id) VALUES (1)');
      if (withTx) {
        await installTriggers(db, extraCols: ', tx_id', extraVals: _txVal);
      } else {
        await installTriggers(db);
      }
      final sw = Stopwatch()..start();
      await db.transaction((txn) async {
        final b = txn.batch();
        for (var k = 0; k < 5000; k++) {
          b.rawInsert('INSERT INTO items(id, name, qty) VALUES (?, ?, ?)', [k, 'n$k', k]);
        }
        await b.commit(noResult: true);
      });
      sw.stop();
      await db.close();
      return sw.elapsedMicroseconds;
    }

    int median(List<int> xs) => (List.of(xs)..sort())[xs.length ~/ 2];
    final base = <int>[], withTx = <int>[];
    for (var i = 0; i < 7; i++) {
      base.add(await run(false, i));
      withTx.add(await run(true, i));
    }
    return {
      'median_us_without_tx': median(base),
      'median_us_with_tx': median(withTx),
      'raw_us_without_tx': base,
      'raw_us_with_tx': withTx,
    };
  });

  return r;
}
