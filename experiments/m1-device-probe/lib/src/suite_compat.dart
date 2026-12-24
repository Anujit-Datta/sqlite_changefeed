// E1 and E2: SQLite feature availability and trigger behaviour (P01 to P14,
// P16) on the platform SQLite reached through the adapter.
//
// The probes are a Dart port of experiments/m0-trigger-probe/probe.py, with
// one deliberate change: keys and row images are encoded with quote(), not
// JSON, so that missing JSON support (question Q-01) cannot hide the other
// results. JSON is probed separately (F02 to F05, P10).
//
// NON-PRODUCTION EXPERIMENT CODE.

import 'harness.dart';

Future<Recorder> runCompatSuite(ProbeContext ctx) async {
  final r = Recorder('compat');
  await _features(ctx, r);
  await _behaviour(ctx, r);
  return r;
}

Future<void> _features(ProbeContext ctx, Recorder r) async {
  final db = await ctx.fresh('features');
  Future<void> sel(String id, String q, String sql, String ref) =>
      r.probe(id, q, ref, () => scalar(db, sql));

  await sel('F01', 'SQLite library version', 'SELECT sqlite_version()',
      'sqlite.org/lang_corefunc.html#sqlite_version');
  await sel('F02', 'Is json_object() available? (Q-01)',
      "SELECT json_object('a', 1, 'b', 'x')", 'sqlite.org/json1.html');
  await sel('F03', 'Is json_array() available? (Q-01)',
      "SELECT json_array(1, 'a', NULL)", 'sqlite.org/json1.html');
  await sel('F04', 'Is json_valid() available?', "SELECT json_valid('[1]')",
      'sqlite.org/json1.html');
  await sel('F05', 'Is the ->> operator available? (3.38.0)',
      "SELECT json('{\"a\":1}') ->> '\$.a'", 'sqlite.org/json1.html#jptr');
  await sel('F06', 'Is printf() available?', "SELECT printf('%d-%s', 7, 'x')",
      'sqlite.org/printf.html');
  await sel('F07', 'Is iif() available? (3.32.0)', "SELECT iif(1, 'y', 'n')",
      'sqlite.org/lang_corefunc.html#iif');
  await sel('F08', 'Is unixepoch() available? (3.38.0)',
      "SELECT unixepoch('2026-01-01')", 'sqlite.org/lang_datefunc.html');
  await sel('F09', 'Are window functions available? (3.25.0)',
      'SELECT sum(x) OVER () FROM (SELECT 1 AS x UNION ALL SELECT 2)',
      'sqlite.org/windowfunctions.html');
  await sel('F10', 'quote(), hex() and typeof() basics',
      "SELECT quote(1) || '|' || hex(x'00ff') || '|' || typeof(1.5)",
      'sqlite.org/lang_corefunc.html');

  await r.probe('F11', 'Is UPSERT available? (3.24.0)',
      'sqlite.org/lang_upsert.html', () async {
    await db.execute('CREATE TABLE up(id INTEGER PRIMARY KEY, v INTEGER)');
    await db.execute('INSERT INTO up VALUES (1, 1)');
    await db.execute('INSERT INTO up VALUES (1, 2) '
        'ON CONFLICT(id) DO UPDATE SET v = excluded.v');
    return scalar(db, 'SELECT v FROM up WHERE id = 1');
  });
  await r.probe('F12', 'Is RETURNING available? (3.35.0)',
      'sqlite.org/lang_returning.html', () async {
    await db.execute('CREATE TABLE ret(id INTEGER PRIMARY KEY, v TEXT)');
    return db.rawQuery("INSERT INTO ret(v) VALUES ('a') RETURNING id");
  });
  await r.probe('F13', 'Is ALTER TABLE RENAME COLUMN available? (3.25.0)',
      'sqlite.org/lang_altertable.html', () async {
    await db.execute('CREATE TABLE ren(a INTEGER)');
    await db.execute('ALTER TABLE ren RENAME COLUMN a TO b');
    return scalar(db, "SELECT sql FROM sqlite_master WHERE name = 'ren'");
  });
  await r.probe('F14', 'Is ALTER TABLE DROP COLUMN available? (3.35.0)',
      'sqlite.org/lang_altertable.html', () async {
    await db.execute('CREATE TABLE dropc(a INTEGER, b INTEGER)');
    await db.execute('ALTER TABLE dropc DROP COLUMN b');
    return scalar(db, "SELECT sql FROM sqlite_master WHERE name = 'dropc'");
  });
  await r.probe('F15', 'Are STRICT tables available? (3.37.0)',
      'sqlite.org/stricttables.html', () async {
    await db.execute('CREATE TABLE st(a INTEGER) STRICT');
    return 'created';
  });
  await r.probe('F16', 'Which json functions does PRAGMA function_list report?',
      'sqlite.org/pragma.html#pragma_function_list', () async {
    final rows = await db.rawQuery('PRAGMA function_list');
    final names = {for (final x in rows) x['name']}.whereType<String>();
    return (names.where((n) => n.startsWith('json')).toList()..sort());
  });
  await r.probe(
      'F17',
      'A trigger that calls an unknown function: does CREATE TRIGGER fail, '
          'or does the application write fail later?',
      'sqlite.org/lang_createtrigger.html', () async {
    await db.execute('CREATE TABLE fnt(id INTEGER PRIMARY KEY)');
    await db.execute('CREATE TABLE fnlog(v TEXT)');
    final create = await outcome(() async {
      await db.execute('CREATE TRIGGER fnt_ai AFTER INSERT ON fnt BEGIN '
          'INSERT INTO fnlog VALUES (cf_no_such_function(NEW.id)); END');
      return 'created';
    });
    final write = await outcome(() async {
      await db.execute('INSERT INTO fnt VALUES (1)');
      return 'write succeeded';
    });
    final rows = await scalar(db, 'SELECT count(*) FROM fnt');
    return {'create_trigger': create, 'app_write': write, 'rows_in_table': rows};
  });
  await db.close();
}

Future<void> _behaviour(ProbeContext ctx, Recorder r) async {
  await r.probe('P01', 'AFTER INSERT/UPDATE/DELETE triggers capture each row change',
      'sqlite.org/lang_createtrigger.html', () async {
    final db = await freshItemsDb(ctx, 'p01');
    await db.execute("INSERT INTO items(id, name, qty) VALUES (1, 'kbd', 5)");
    await db.execute('UPDATE items SET qty = 4 WHERE id = 1');
    await db.execute('DELETE FROM items WHERE id = 1');
    final o = await ops(db);
    await db.close();
    return o;
  });

  await r.probe('P02', 'Rolled-back transaction leaves neither row nor event',
      'sqlite.org/lang_transaction.html', () async {
    final db = await freshItemsDb(ctx, 'p02');
    await outcome(() => db.transaction((txn) async {
          await txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
          throw IntentionalRollback();
        }));
    final res = {
      'rows': await scalar(db, 'SELECT count(*) FROM items'),
      'events': (await events(db)).length,
    };
    await db.close();
    return res;
  });

  await r.probe('P03', "ROLLBACK TO savepoint removes only that savepoint's events",
      'sqlite.org/lang_savepoint.html', () async {
    final db = await freshItemsDb(ctx, 'p03');
    await db.transaction((txn) async {
      await txn.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
      await txn.execute('SAVEPOINT sp1');
      await txn.execute("INSERT INTO items(id, name) VALUES (2, 'b')");
      await txn.execute('ROLLBACK TO sp1');
      await txn.execute('RELEASE sp1');
    });
    final e = [for (final x in await events(db)) x[2]];
    await db.close();
    return e;
  });

  for (final flag in ['OFF', 'ON']) {
    await r.probe('P04-$flag',
        'INSERT OR REPLACE deleting a conflicting row, recursive_triggers=$flag',
        'sqlite.org/lang_conflict.html (REPLACE)', () async {
      final db = await freshItemsDb(ctx, 'p04_$flag');
      final readBack = await setPragma(db, 'recursive_triggers', flag);
      await db.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
      // Conflicts on UNIQUE(name), so row 1 is deleted by REPLACE.
      await db.execute("INSERT OR REPLACE INTO items(id, name) VALUES (2, 'a')");
      final e = [for (final x in await events(db)) '${x[1]}:${x[2]}'];
      await db.close();
      return {'pragma_read_back': readBack, 'events': e};
    });
  }

  await r.probe('P05', 'UPSERT (ON CONFLICT DO UPDATE) is captured as I then U',
      'sqlite.org/lang_upsert.html', () async {
    final db = await freshItemsDb(ctx, 'p05');
    await db.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 1)");
    await db.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 9) "
        'ON CONFLICT(id) DO UPDATE SET qty = excluded.qty');
    final o = await ops(db);
    await db.close();
    return o;
  });

  await r.probe('P06', 'WITHOUT ROWID table with composite key is captured by triggers',
      'sqlite.org/withoutrowid.html', () async {
    final db = await freshItemsDb(ctx, 'p06');
    await db.execute('CREATE TABLE stock(store TEXT, sku TEXT, qty INTEGER, '
        'PRIMARY KEY(store, sku)) WITHOUT ROWID');
    await installTriggers(db,
        table: 'stock', keyCols: ['store', 'sku'], cols: ['store', 'sku', 'qty']);
    await db.execute("INSERT INTO stock VALUES ('dhaka', 'kbd', 3)");
    await db.execute("UPDATE stock SET qty = 2 WHERE store = 'dhaka' AND sku = 'kbd'");
    final e = await events(db);
    await db.close();
    return e;
  });

  await r.probe('P07', 'DELETE without WHERE on a table with triggers emits one event per row',
      'sqlite.org/lang_delete.html (truncate optimization)', () async {
    final db = await freshItemsDb(ctx, 'p07');
    for (var i = 1; i <= 5; i++) {
      await db.execute('INSERT INTO items(id, name) VALUES (?, ?)', [i, 'n$i']);
    }
    await db.execute('DELETE FROM items');
    final n = (await ops(db)).where((o) => o == 'D').length;
    await db.close();
    return n;
  });

  await r.probe('P08', 'Write through a second connection (no app code involved) is captured',
      'sqlite.org/lang_createtrigger.html', () async {
    final db = await freshItemsDb(ctx, 'p08', singleInstance: false);
    final other = await ctx.reopen('p08');
    await other.execute(
        "INSERT INTO items(id, name) VALUES (7, 'from-other-connection')");
    await other.close();
    final e = [for (final x in await events(db)) x[2]];
    await db.close();
    return e;
  });

  await r.probe('P09', 'TEMP trigger fires only for the connection that created it',
      'sqlite.org/lang_createtrigger.html (TEMP triggers)', () async {
    final db = await ctx.fresh('p09', singleInstance: false);
    await db.execute(changeLogDdl);
    await db.execute('CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT)');
    await db.execute('CREATE TEMP TRIGGER t_ai AFTER INSERT ON main.items BEGIN '
        "INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items', 'I', quote(NEW.id)); END");
    final other = await ctx.reopen('p09');
    await other.execute("INSERT INTO items(id, name) VALUES (1, 'x')");
    await other.close();
    await db.execute("INSERT INTO items(id, name) VALUES (2, 'y')");
    final e = [for (final x in await events(db)) x[2]];
    await db.close();
    return e;
  });

  await r.probe('P10', 'json_object() with a BLOB argument, and with hex()',
      'sqlite.org/json1.html (json_object)', () async {
    final db = await ctx.fresh('p10');
    final res = {
      'raw_blob': await outcome(() => scalar(db, "SELECT json_object('b', x'00ff')")),
      'hex_encoded':
          await outcome(() => scalar(db, "SELECT json_object('b', hex(x'00ff'))")),
    };
    await db.close();
    return res;
  });

  await r.probe('P11', 'UPDATE that changes nothing fires the trigger unless a WHEN clause filters it',
      'sqlite.org/lang_createtrigger.html (WHEN)', () async {
    final db = await freshItemsDb(ctx, 'p11');
    await db.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 1)");
    await db.execute('UPDATE items SET qty = 1 WHERE id = 1');
    final noop = (await ops(db)).where((o) => o == 'U').length;
    await db.execute('DROP TRIGGER "_cf_items_au"');
    await db.execute('CREATE TRIGGER "_cf_items_au" AFTER UPDATE ON items '
        'WHEN OLD.name IS NOT NEW.name OR OLD.qty IS NOT NEW.qty BEGIN '
        "INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items', 'U', quote(NEW.id)); END");
    await db.execute('UPDATE items SET qty = 1 WHERE id = 1');
    final filtered = (await ops(db)).where((o) => o == 'U').length - noop;
    await db.close();
    return {'unfiltered_events': noop, 'filtered_events': filtered};
  });

  await r.probe('P12', 'ALTER TABLE DROP COLUMN on a column referenced by a capture trigger, and the next application write',
      'sqlite.org/lang_altertable.html (DROP COLUMN)', () async {
    final db = await freshItemsDb(ctx, 'p12');
    final drop = await outcome(() async {
      await db.execute('ALTER TABLE items DROP COLUMN qty');
      return 'succeeded';
    });
    // If the drop succeeded, the capture trigger still names the dropped
    // column. Does the application's next write still work?
    final write = await outcome(() async {
      await db.execute("INSERT INTO items(id, name) VALUES (1, 'after-drop')");
      return 'write succeeded';
    });
    final res = {
      'drop_column': drop,
      'legacy_alter_table': await outcome(() => pragma(db, 'legacy_alter_table')),
      'next_app_write': write,
      'events': await outcome(() => ops(db)),
    };
    await db.close();
    return res;
  });

  await r.probe('P13', 'RENAME COLUMN rewrites column references inside trigger bodies',
      'sqlite.org/lang_altertable.html (RENAME COLUMN)', () async {
    final db = await freshItemsDb(ctx, 'p13');
    await db.execute('ALTER TABLE items RENAME COLUMN qty TO quantity');
    final body = await scalar(
            db, "SELECT sql FROM sqlite_master WHERE name = '_cf_items_ai'")
        as String;
    await db.close();
    return {
      'new_name_in_body': body.contains('NEW."quantity"') || body.contains('NEW.quantity'),
      'old_name_in_body': body.contains('NEW."qty"'),
    };
  });

  for (final (ddl, label) in [
    ('INTEGER PRIMARY KEY', 'rowid'),
    ('INTEGER PRIMARY KEY AUTOINCREMENT', 'autoincrement'),
  ]) {
    await r.probe('P14-$label', 'Next sequence after deleting the newest entries ($label)',
        'sqlite.org/autoinc.html', () async {
      final db = await ctx.fresh('p14_$label');
      await db.execute('CREATE TABLE log(seq $ddl, v TEXT)');
      for (final v in ['a', 'b', 'c']) {
        await db.execute('INSERT INTO log(v) VALUES (?)', [v]);
      }
      await db.execute('DELETE FROM log WHERE seq >= 2');
      await db.execute("INSERT INTO log(v) VALUES ('d')");
      final s = await scalar(db, 'SELECT max(seq) FROM log');
      await db.close();
      return s;
    });
  }

  await r.probe('P16', 'quote() keeps storage classes distinct (detailed round-trip tests are in E5)',
      'sqlite.org/lang_corefunc.html (quote)', () async {
    final db = await ctx.fresh('p16');
    final row = (await db.rawQuery("SELECT quote(1) AS a, quote('1') AS b, "
            "quote(x'00ff') AS c, quote(NULL) AS d, quote('it''s') AS e"))
        .first;
    await db.close();
    return row.values.toList();
  });
}
