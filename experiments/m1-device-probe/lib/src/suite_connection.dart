// E3: sqflite connection model and recursive_triggers (question Q-02,
// requirement FR-013, risk R-05).
//
// PRAGMA recursive_triggers is a per-connection setting. The adapter can only
// close the INSERT OR REPLACE gap (P04) if it can set the pragma on every
// native connection that writes to the database. These probes check whether
// a sqflite Database keeps the setting across the calls an app makes, and
// what happens with connections the adapter is not given.
//
// NON-PRODUCTION EXPERIMENT CODE.

import 'package:sqflite_common/sqlite_api.dart';

import 'harness.dart';

Future<Recorder> runConnectionSuite(ProbeContext ctx) async {
  final r = Recorder('connection');

  Future<List<String>> replaceEvents(DatabaseExecutor db, int base) async {
    await db.execute("INSERT INTO items(id, name) VALUES ($base, 'k$base')");
    await db.execute(
        "INSERT OR REPLACE INTO items(id, name) VALUES (${base + 1}, 'k$base')");
    final rows = await db.rawQuery(
        "SELECT op, pk FROM _cf_changes WHERE pk IN ('$base', '${base + 1}') ORDER BY seq");
    return [for (final x in rows) '${x['op']}:${x['pk']}'];
  }

  await r.probe('C01', 'Does recursive_triggers stay ON across ordinary calls, a transaction, a batch and 50 queries on one Database?',
      'sqlite.org/pragma.html#pragma_recursive_triggers', () async {
    final db = await freshItemsDb(ctx, 'c01');
    final readings = <Object?>[];
    readings.add(await setPragma(db, 'recursive_triggers', 'ON'));
    for (var i = 0; i < 50; i++) {
      await db.rawQuery('SELECT count(*) FROM items');
      if (i % 10 == 0) readings.add(await pragma(db, 'recursive_triggers'));
    }
    await db.transaction((txn) async {
      readings.add(await pragma(txn, 'recursive_triggers'));
    });
    final b = db.batch()..rawQuery('PRAGMA recursive_triggers');
    final batchRes = await b.commit();
    readings.add(batchRes.toString());
    final ev = await replaceEvents(db, 10);
    await db.close();
    return {'readings': readings, 'replace_events': ev};
  });

  await r.probe('C02', 'Do 20 concurrent queries on one Database all see the setting (would reveal a pool of native connections)?',
      'ADR-0008; sqflite connection model', () async {
    final db = await freshItemsDb(ctx, 'c02');
    await setPragma(db, 'recursive_triggers', 'ON');
    final rollback =
        await Future.wait([for (var i = 0; i < 20; i++) pragma(db, 'recursive_triggers')]);
    final wal = await setPragma(db, 'journal_mode', "'wal'");
    final inWal =
        await Future.wait([for (var i = 0; i < 20; i++) pragma(db, 'recursive_triggers')]);
    await db.close();
    return {'rollback_journal': rollback.toSet().toList(), 'journal_mode_after_set': wal, 'wal': inWal.toSet().toList()};
  });

  await r.probe('C03', 'Is the setting applied through onConfigure, and does it survive close and reopen?',
      'sqflite OpenDatabaseOptions.onConfigure', () async {
    final db = await ctx.fresh('c03', onConfigure: (d) async {
      await d.rawQuery('PRAGMA recursive_triggers = ON');
    });
    await db.execute(changeLogDdl);
    await db.execute(itemsDdl);
    await installTriggers(db);
    final viaConfigure = await pragma(db, 'recursive_triggers');
    final ev = await replaceEvents(db, 20);
    await db.close();
    final plain = await ctx.reopen('c03', singleInstance: true);
    final afterReopenWithoutConfigure = await pragma(plain, 'recursive_triggers');
    await plain.close();
    return {
      'via_onConfigure': viaConfigure,
      'replace_events': ev,
      'after_reopen_without_onConfigure': afterReopenWithoutConfigure,
    };
  });

  await r.probe('C04', 'Does opening the same path twice with singleInstance: true return the same Database object?',
      'sqflite openDatabase singleInstance', () async {
    final a = await freshItemsDb(ctx, 'c04');
    await setPragma(a, 'recursive_triggers', 'ON');
    final b = await ctx.reopen('c04', singleInstance: true);
    final res = {
      'identical': identical(a, b),
      'pragma_on_second_handle': await pragma(b, 'recursive_triggers'),
    };
    await a.close();
    if (!identical(a, b)) await b.close();
    return res;
  });

  await r.probe('C05', 'A second Database opened with singleInstance: false: does it inherit the setting, and is a REPLACE delete lost there?',
      'sqlite.org/lang_conflict.html (REPLACE); FR-013', () async {
    final a = await freshItemsDb(ctx, 'c05', singleInstance: false);
    await setPragma(a, 'recursive_triggers', 'ON');
    final b = await ctx.reopen('c05');
    final res = {
      'pragma_on_first': await pragma(a, 'recursive_triggers'),
      'pragma_on_second': await pragma(b, 'recursive_triggers'),
      'replace_events_on_second': await replaceEvents(b, 30),
    };
    await b.close();
    await a.close();
    return res;
  });

  await r.probe('C06', 'Does setting the pragma inside a transaction take effect?',
      'sqlite.org/pragma.html#pragma_recursive_triggers', () async {
    final db = await freshItemsDb(ctx, 'c06');
    final inside = await outcome(() => db.transaction((txn) async {
          await txn.rawQuery('PRAGMA recursive_triggers = ON');
          return pragma(txn, 'recursive_triggers');
        }));
    final after = await pragma(db, 'recursive_triggers');
    final ev = await replaceEvents(db, 40);
    await db.close();
    return {'read_inside_transaction': inside, 'read_after_commit': after, 'replace_events': ev};
  });

  await r.probe('C07', 'Does db.insert(conflictAlgorithm: replace) produce the delete event when the pragma is ON?',
      'sqflite ConflictAlgorithm.replace; FR-013', () async {
    final db = await freshItemsDb(ctx, 'c07');
    await setPragma(db, 'recursive_triggers', 'ON');
    await db.insert('items', {'id': 1, 'name': 'a'});
    await db.insert('items', {'id': 2, 'name': 'a'},
        conflictAlgorithm: ConflictAlgorithm.replace);
    final e = [for (final x in await events(db)) '${x[1]}:${x[2]}'];
    await db.close();
    return e;
  });

  for (final flag in ['OFF', 'ON']) {
    await r.probe('C08-$flag',
        'An application trigger that updates its own table: how deep does it run with recursive_triggers=$flag (risk R-06)?',
        'sqlite.org/lang_createtrigger.html; sqlite.org/limits.html#max_trigger_depth',
        () async {
      final db = await freshItemsDb(ctx, 'c08_$flag');
      await setPragma(db, 'recursive_triggers', flag);
      // Application-style trigger: bumps qty on its own row until it reaches 5.
      await db.execute('CREATE TRIGGER app_bump AFTER UPDATE ON items '
          'WHEN NEW.qty < 5 BEGIN UPDATE items SET qty = qty + 1 WHERE id = NEW.id; END');
      await db.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 0)");
      final upd = await outcome(() async {
        await db.execute('UPDATE items SET qty = 1 WHERE id = 1');
        return 'ok';
      });
      final res = {
        'update': upd,
        'final_qty': await scalar(db, 'SELECT qty FROM items WHERE id = 1'),
        'events': await ops(db),
      };
      await db.close();
      return res;
    });
  }

  await r.probe('C09', 'sqflite Android-managed WAL (androidWalEnabled: true): do queries still see the setting, and is the REPLACE delete captured?',
      'sqflite OpenDatabaseOptionsSqflitePlugin.androidWalEnabled; Android SQLiteConnectionPool', () async {
    final build = ctx.androidWalOptions;
    if (build == null) return 'not applicable: no Android-managed WAL option on this adapter or platform';
    final out = <String, Object?>{};
    for (final via in ['rawQuery', 'onConfigure']) {
      final path = await ctx.pathFor('c09_$via');
      await ctx.factory.deleteDatabase(path);
      final db = await ctx.factory.openDatabase(path,
          options: build(
              singleInstance: true,
              onConfigure: via == 'onConfigure'
                  ? (d) async => d.rawQuery('PRAGMA recursive_triggers = ON')
                  : null));
      await db.execute(changeLogDdl);
      await db.execute(itemsDdl);
      await installTriggers(db);
      if (via == 'rawQuery') await db.rawQuery('PRAGMA recursive_triggers = ON');
      final reads = await Future.wait(
          [for (var i = 0; i < 20; i++) pragma(db, 'recursive_triggers')]);
      final inTxn = await db.transaction((txn) => pragma(txn, 'recursive_triggers'));
      out[via] = {
        'journal_mode': await pragma(db, 'journal_mode'),
        'concurrent_reads': reads,
        'read_inside_transaction': inTxn,
        'replace_events': await replaceEvents(db, 50),
      };
      await db.close();
    }
    return out;
  });

  return r;
}
