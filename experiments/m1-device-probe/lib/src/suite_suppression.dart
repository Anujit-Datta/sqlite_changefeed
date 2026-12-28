// E4: remote-apply suppression (FR-024, risk R-10).
//
// Design under test (docs/specs/sqlite-trigger-design.md, section 4): a
// single-row table `_cf_context` holds a `suppress` flag that capture
// triggers check in their WHEN clause. A remote-apply scope sets the flag,
// applies remote rows and clears the flag inside one write transaction.
// The claim to check: because SQLite allows one writer at a time and the
// flag change is uncommitted while set, no other connection's write can be
// suppressed by mistake.
//
// NON-PRODUCTION EXPERIMENT CODE.

import 'dart:async';

import 'package:sqflite_common/sqlite_api.dart';

import 'harness.dart';

const String contextDdl = 'CREATE TABLE _cf_context('
    'id INTEGER PRIMARY KEY CHECK (id = 1), '
    'suppress INTEGER NOT NULL DEFAULT 0, '
    'tx INTEGER, '
    'tx_next INTEGER NOT NULL DEFAULT 0)';

const String suppressWhen =
    '(SELECT suppress FROM _cf_context WHERE id = 1) = 0';

/// Items table, change log, `_cf_context` and suppression-aware triggers.
Future<Database> freshSuppressionDb(ProbeContext ctx, String name,
    {bool singleInstance = true, String journalMode = 'delete'}) async {
  final db = await ctx.fresh(name, singleInstance: singleInstance);
  await db.rawQuery("PRAGMA journal_mode = '$journalMode'");
  await db.execute(changeLogDdl);
  await db.execute(itemsDdl);
  await db.execute(contextDdl);
  await db.execute('INSERT INTO _cf_context(id) VALUES (1)');
  await installTriggers(db, when: suppressWhen);
  return db;
}

Future<Object?> flag(DatabaseExecutor db) =>
    scalar(db, 'SELECT suppress FROM _cf_context WHERE id = 1');

/// The remote-apply scope as specified: set, apply, clear, all in [txn].
Future<void> applyRemote(Transaction txn, List<int> ids,
    {Duration pause = Duration.zero}) async {
  await txn.execute('UPDATE _cf_context SET suppress = 1 WHERE id = 1');
  for (final id in ids) {
    await txn.execute("INSERT INTO items(id, name) VALUES ($id, 'remote$id')");
    if (pause > Duration.zero) await Future<void>.delayed(pause);
  }
  await txn.execute('UPDATE _cf_context SET suppress = 0 WHERE id = 1');
}

Future<Recorder> runSuppressionSuite(ProbeContext ctx) async {
  final r = Recorder('suppression');

  await r.probe('S01', 'Sequential baseline: remote rows are not captured, a later local write is',
      'docs/specs/sqlite-trigger-design.md section 4', () async {
    final db = await freshSuppressionDb(ctx, 's01');
    await db.transaction((txn) => applyRemote(txn, [1, 2]));
    await db.execute("INSERT INTO items(id, name) VALUES (3, 'local')");
    final res = {
      'rows': await scalar(db, 'SELECT count(*) FROM items'),
      'events': await events(db),
      'flag_after': await flag(db),
    };
    await db.close();
    return res;
  });

  await r.probe('S02', 'Error inside the scope: does rollback restore the flag and drop the applied rows?',
      'sqlite.org/lang_transaction.html', () async {
    final db = await freshSuppressionDb(ctx, 's02');
    final res = await outcome(() => db.transaction((txn) async {
          await txn.execute('UPDATE _cf_context SET suppress = 1 WHERE id = 1');
          await txn.execute("INSERT INTO items(id, name) VALUES (1, 'remote1')");
          throw IntentionalRollback();
        }));
    await db.execute("INSERT INTO items(id, name) VALUES (2, 'local')");
    final out = {
      'transaction': res,
      'flag_after': await flag(db),
      'rows': await scalar(db, 'SELECT group_concat(id) FROM items'),
      'events': await events(db),
    };
    await db.close();
    return out;
  });

  await r.probe('S03', 'Fault injection: the scope commits without clearing the flag. What happens to later local writes?',
      'risk R-10', () async {
    final db = await freshSuppressionDb(ctx, 's03');
    await db.transaction((txn) async {
      await txn.execute('UPDATE _cf_context SET suppress = 1 WHERE id = 1');
      await txn.execute("INSERT INTO items(id, name) VALUES (1, 'remote1')");
    });
    await db.execute("INSERT INTO items(id, name) VALUES (2, 'local')");
    final out = {
      'flag_after_commit': await flag(db),
      'events': await events(db),
    };
    await db.close();
    return out;
  });

  for (final mode in ['delete', 'wal']) {
    await r.probe('S04-$mode',
        'Concurrent writer on a second connection while a remote-apply scope is open ($mode journal): is its write captured?',
        'sqlite.org/lockingv3.html; sqlite.org/wal.html', () async {
      final a = await freshSuppressionDb(ctx, 's04_$mode',
          singleInstance: false, journalMode: mode);
      final b = await ctx.reopen('s04_$mode');
      await setPragma(b, 'busy_timeout', 5000);
      final sw = Stopwatch()..start();
      int? aCommitMs;
      final fa = a.transaction((txn) async {
        await applyRemote(txn, [1, 2, 3], pause: const Duration(milliseconds: 150));
      }).then((_) => aCommitMs = sw.elapsedMilliseconds);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final bStart = sw.elapsedMilliseconds;
      final bRes = await outcome(() async {
        await b.execute("INSERT INTO items(id, name) VALUES (100, 'local-concurrent')");
        return 'ok';
      });
      final bDoneMs = sw.elapsedMilliseconds;
      await fa;
      final out = {
        'b_started_ms': bStart,
        'b_write': bRes,
        'b_finished_ms': bDoneMs,
        'a_committed_ms': aCommitMs,
        'events': await events(a),
        'flag_after': await flag(a),
      };
      await b.close();
      await a.close();
      return out;
    });
  }

  await r.probe('S05', 'Same Database object: a write issued outside the transaction while the scope is open',
      'sqflite transaction locking', () async {
    final db = await freshSuppressionDb(ctx, 's05');
    final sw = Stopwatch()..start();
    int? commitMs;
    final fa = db.transaction((txn) async {
      await applyRemote(txn, [1, 2], pause: const Duration(milliseconds: 150));
    }).then((_) => commitMs = sw.elapsedMilliseconds);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final bRes = await outcome(() async {
      await db.execute("INSERT INTO items(id, name) VALUES (100, 'local-same-db')");
      return 'ok';
    });
    final bDoneMs = sw.elapsedMilliseconds;
    await fa;
    final out = {
      'outside_write': bRes,
      'outside_write_finished_ms': bDoneMs,
      'scope_committed_ms': commitMs,
      'events': await events(db),
    };
    await db.close();
    return out;
  });

  await r.probe('S06a', 'WAL: a second connection runs a raw BEGIN and reads before the scope commits, then writes. Is the write captured or refused?',
      'sqlite.org/wal.html; SQLITE_BUSY_SNAPSHOT', () async {
    final a = await freshSuppressionDb(ctx, 's06a',
        singleInstance: false, journalMode: 'wal');
    final b = await ctx.reopen('s06a');
    await setPragma(b, 'busy_timeout', 2000);
    final begin = await outcome(() async {
      await b.execute('BEGIN');
      return 'ok';
    });
    final flagSeenByB = await outcome(() => flag(b));
    final scope = await outcome(() async {
      await a.transaction((txn) => applyRemote(txn, [1]));
      return 'committed';
    });
    final write = await outcome(() async {
      await b.execute("INSERT INTO items(id, name) VALUES (100, 'local-after-read')");
      return 'ok';
    });
    final end = await outcome(() async {
      await b.execute('COMMIT');
      return 'committed';
    });
    await outcome(() => b.execute('ROLLBACK'));
    final out = {
      'b_begin': begin,
      'flag_seen_by_b_before': flagSeenByB,
      'scope': scope,
      'b_write': write,
      'b_commit': end,
      'events': await events(a),
    };
    await b.close();
    await a.close();
    return out;
  });

  await r.probe('S06b', 'WAL: a second connection holds an open read cursor from before the scope committed, then writes',
      'sqlite.org/wal.html; sqflite rawQueryCursor', () async {
    final a = await freshSuppressionDb(ctx, 's06b',
        singleInstance: false, journalMode: 'wal');
    for (var i = 1; i <= 3; i++) {
      await a.execute("INSERT INTO items(id, name) VALUES ($i, 'local$i')");
    }
    final b = await ctx.reopen('s06b');
    await setPragma(b, 'busy_timeout', 2000);
    final cursor = await b.rawQueryCursor('SELECT id FROM items ORDER BY id', null, bufferSize: 1);
    await cursor.moveNext();
    final scope = await outcome(() async {
      await a.transaction((txn) => applyRemote(txn, [10]));
      return 'committed';
    });
    final write = await outcome(() async {
      await b.execute("INSERT INTO items(id, name) VALUES (100, 'local-with-open-cursor')");
      return 'ok';
    });
    await cursor.close();
    final out = {
      'scope': scope,
      'b_write': write,
      'events': [for (final e in await events(a)) e[2]],
    };
    await b.close();
    await a.close();
    return out;
  });

  await r.probe('S07', 'Can a persistent trigger read a connection-local TEMP table (an alternative to a shared flag)?',
      'sqlite.org/lang_createtrigger.html', () async {
    final db = await ctx.fresh('s07');
    await db.execute(changeLogDdl);
    await db.execute(itemsDdl);
    await db.execute('CREATE TEMP TABLE cf_local(suppress INTEGER)');
    await db.execute('INSERT INTO temp.cf_local VALUES (0)');
    final create = await outcome(() async {
      await db.execute('CREATE TRIGGER "_cf_items_ai" AFTER INSERT ON items '
          'WHEN (SELECT suppress FROM cf_local) = 0 BEGIN '
          "INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items', 'I', quote(NEW.id)); END");
      return 'created';
    });
    final write = await outcome(() async {
      await db.execute("INSERT INTO items(id, name) VALUES (1, 'a')");
      return 'ok';
    });
    final out = {
      'create_trigger': create,
      'write': write,
      'events': await outcome(() => events(db)),
    };
    await db.close();
    return out;
  });

  return r;
}
