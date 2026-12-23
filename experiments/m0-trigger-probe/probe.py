#!/usr/bin/env python3
"""M0 trigger-behaviour probe for sqlite_changefeed.

NON-PRODUCTION EXPERIMENT. This script exists only to gather evidence for the
M0 specification review. It is not part of any package and must not be used as
a reference implementation.

It exercises the *host* SQLite library linked into Python's standard-library
`sqlite3` module. Results describe that SQLite build only. They do not prove
behaviour on Android, iOS, sqflite, package:sqlite3 or Drift; those are M1
compatibility tasks (see docs/requirements/compatibility-matrix.md).

Run:  python3 -I experiments/m0-trigger-probe/probe.py
Needs only the Python standard library. Uses temporary files and deletes them.
"""

import os
import platform
import sqlite3
import tempfile
import time

RESULTS = []


def record(probe_id, title, observed, expectation_source):
    RESULTS.append((probe_id, title, observed, expectation_source))
    print(f"[{probe_id}] {title}\n    observed: {observed}\n    reference: {expectation_source}\n")


def connect(path):
    # isolation_level=None: autocommit; transactions are controlled explicitly.
    con = sqlite3.connect(path, isolation_level=None)
    return con


CHANGE_LOG = """
CREATE TABLE IF NOT EXISTS _cf_changes (
  seq        INTEGER PRIMARY KEY AUTOINCREMENT,
  tbl        TEXT    NOT NULL,
  op         TEXT    NOT NULL CHECK (op IN ('I','U','D')),
  pk         TEXT    NOT NULL,
  new_row    TEXT,
  old_row    TEXT
);
"""


def install_item_triggers(con, table="items", pk_expr_new="json_array(NEW.id)",
                          pk_expr_old="json_array(OLD.id)",
                          new_obj="json_object('id', NEW.id, 'name', NEW.name, 'qty', NEW.qty)",
                          old_obj="json_object('id', OLD.id, 'name', OLD.name, 'qty', OLD.qty)"):
    con.executescript(f"""
    CREATE TRIGGER IF NOT EXISTS _cf_{table}_ai AFTER INSERT ON {table} BEGIN
      INSERT INTO _cf_changes(tbl, op, pk, new_row) VALUES ('{table}', 'I', {pk_expr_new}, {new_obj});
    END;
    CREATE TRIGGER IF NOT EXISTS _cf_{table}_au AFTER UPDATE ON {table} BEGIN
      INSERT INTO _cf_changes(tbl, op, pk, new_row, old_row) VALUES ('{table}', 'U', {pk_expr_new}, {new_obj}, {old_obj});
    END;
    CREATE TRIGGER IF NOT EXISTS _cf_{table}_ad AFTER DELETE ON {table} BEGIN
      INSERT INTO _cf_changes(tbl, op, pk, old_row) VALUES ('{table}', 'D', {pk_expr_old}, {old_obj});
    END;
    """)


def events(con):
    return con.execute("SELECT seq, tbl, op, pk FROM _cf_changes ORDER BY seq").fetchall()


def fresh_db(tmpdir, name):
    path = os.path.join(tmpdir, name)
    con = connect(path)
    con.executescript(CHANGE_LOG)
    con.execute("CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, qty INTEGER NOT NULL DEFAULT 0)")
    install_item_triggers(con)
    return path, con


def main():
    print(f"SQLite version: {sqlite3.sqlite_version}")
    print(f"Python: {platform.python_version()}  Platform: {platform.platform()}\n")

    with tempfile.TemporaryDirectory() as tmp:
        # P01 basic capture
        _, con = fresh_db(tmp, "p01.db")
        con.execute("INSERT INTO items(id, name, qty) VALUES (1, 'kbd', 5)")
        con.execute("UPDATE items SET qty = 4 WHERE id = 1")
        con.execute("DELETE FROM items WHERE id = 1")
        record("P01", "AFTER INSERT/UPDATE/DELETE triggers capture each row change",
               [e[2] for e in events(con)], "sqlite.org/lang_createtrigger.html")
        con.close()

        # P02 rollback atomicity
        _, con = fresh_db(tmp, "p02.db")
        con.execute("BEGIN")
        con.execute("INSERT INTO items(id, name) VALUES (1, 'a')")
        con.execute("ROLLBACK")
        n_rows = con.execute("SELECT count(*) FROM items").fetchone()[0]
        record("P02", "Rolled-back transaction leaves neither row nor event",
               {"rows": n_rows, "events": len(events(con))}, "sqlite.org/lang_transaction.html")
        con.close()

        # P03 savepoint partial rollback
        _, con = fresh_db(tmp, "p03.db")
        con.execute("BEGIN")
        con.execute("INSERT INTO items(id, name) VALUES (1, 'a')")
        con.execute("SAVEPOINT sp1")
        con.execute("INSERT INTO items(id, name) VALUES (2, 'b')")
        con.execute("ROLLBACK TO sp1")
        con.execute("RELEASE sp1")
        con.execute("COMMIT")
        record("P03", "ROLLBACK TO savepoint removes only that savepoint's events",
               [e[3] for e in events(con)], "sqlite.org/lang_savepoint.html")
        con.close()

        # P04 INSERT OR REPLACE with recursive_triggers OFF / ON
        for flag in ("OFF", "ON"):
            _, con = fresh_db(tmp, f"p04_{flag}.db")
            con.execute(f"PRAGMA recursive_triggers = {flag}")
            con.execute("INSERT INTO items(id, name) VALUES (1, 'a')")
            con.execute("INSERT OR REPLACE INTO items(id, name) VALUES (2, 'a')")  # conflicts on UNIQUE(name)
            record(f"P04-{flag}", f"INSERT OR REPLACE deleting a conflicting row, recursive_triggers={flag}",
                   [(e[2], e[3]) for e in events(con)], "sqlite.org/lang_conflict.html (REPLACE)")
            con.close()

        # P05 UPSERT fires UPDATE trigger
        _, con = fresh_db(tmp, "p05.db")
        con.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 1)")
        con.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 9) ON CONFLICT(id) DO UPDATE SET qty = excluded.qty")
        record("P05", "UPSERT (ON CONFLICT DO UPDATE) is captured as I then U",
               [e[2] for e in events(con)], "sqlite.org/lang_upsert.html")
        con.close()

        # P06 WITHOUT ROWID + composite key
        path, con = fresh_db(tmp, "p06.db")
        con.execute("CREATE TABLE stock(store TEXT, sku TEXT, qty INTEGER, PRIMARY KEY(store, sku)) WITHOUT ROWID")
        install_item_triggers(con, table="stock",
                              pk_expr_new="json_array(NEW.store, NEW.sku)", pk_expr_old="json_array(OLD.store, OLD.sku)",
                              new_obj="json_object('store', NEW.store, 'sku', NEW.sku, 'qty', NEW.qty)",
                              old_obj="json_object('store', OLD.store, 'sku', OLD.sku, 'qty', OLD.qty)")
        con.execute("INSERT INTO stock VALUES ('dhaka', 'kbd', 3)")
        con.execute("UPDATE stock SET qty = 2 WHERE store='dhaka' AND sku='kbd'")
        record("P06", "WITHOUT ROWID table with composite key is captured by triggers",
               [(e[1], e[2], e[3]) for e in events(con) if e[1] == 'stock'],
               "sqlite.org/withoutrowid.html; contrast c3ref/update_hook.html")
        con.close()

        # P07 DELETE without WHERE on table that has triggers
        _, con = fresh_db(tmp, "p07.db")
        con.executemany("INSERT INTO items(id, name) VALUES (?, ?)", [(i, f"n{i}") for i in range(1, 6)])
        con.execute("DELETE FROM items")
        record("P07", "DELETE without WHERE on a table with triggers emits one event per row",
               sum(1 for e in events(con) if e[2] == 'D'), "sqlite.org/lang_delete.html (truncate optimization)")
        con.close()

        # P08 write from a second, unrelated connection is captured
        path, con = fresh_db(tmp, "p08.db")
        other = connect(path)
        other.execute("INSERT INTO items(id, name) VALUES (7, 'from-other-connection')")
        other.close()
        record("P08", "Write through a second connection (no app code involved) is captured",
               [e[3] for e in events(con)], "persistent triggers are part of the schema (lang_createtrigger.html)")
        con.close()

        # P09 TEMP trigger is NOT seen by another connection
        path = os.path.join(tmp, "p09.db")
        con = connect(path)
        con.executescript(CHANGE_LOG)
        con.execute("CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT)")
        con.execute("""CREATE TEMP TRIGGER t_ai AFTER INSERT ON main.items BEGIN
                       INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items','I', json_array(NEW.id)); END""")
        other = connect(path)
        other.execute("INSERT INTO items(id, name) VALUES (1, 'x')")
        other.close()
        con.execute("INSERT INTO items(id, name) VALUES (2, 'y')")
        record("P09", "TEMP trigger fires only for the connection that created it",
               [e[3] for e in events(con)], "sqlite.org/lang_createtrigger.html (TEMP triggers)")
        con.close()

        # P10 json_object with a BLOB argument
        _, con = fresh_db(tmp, "p10.db")
        try:
            con.execute("SELECT json_object('b', x'00ff')").fetchone()
            outcome = "no error"
        except sqlite3.Error as exc:  # noqa: PERF203
            outcome = f"error: {exc}"
        hexed = con.execute("SELECT json_object('b', hex(x'00ff'))").fetchone()[0]
        record("P10", "json_object() rejects a plain BLOB; hex() encoding works",
               {"raw_blob": outcome, "hex_encoded": hexed}, "sqlite.org/json1.html (json_object)")
        con.close()

        # P11 no-op UPDATE still fires trigger; WHEN clause can filter it
        _, con = fresh_db(tmp, "p11.db")
        con.execute("INSERT INTO items(id, name, qty) VALUES (1, 'a', 1)")
        con.execute("UPDATE items SET qty = 1 WHERE id = 1")
        noop = sum(1 for e in events(con) if e[2] == 'U')
        con.execute("DROP TRIGGER _cf_items_au")
        con.execute("""CREATE TRIGGER _cf_items_au AFTER UPDATE ON items
                       WHEN OLD.name IS NOT NEW.name OR OLD.qty IS NOT NEW.qty BEGIN
                       INSERT INTO _cf_changes(tbl, op, pk) VALUES ('items','U', json_array(NEW.id)); END""")
        con.execute("UPDATE items SET qty = 1 WHERE id = 1")
        filtered = sum(1 for e in events(con) if e[2] == 'U') - noop
        record("P11", "UPDATE that changes nothing fires the trigger unless a WHEN clause filters it",
               {"unfiltered_events": noop, "filtered_events": filtered}, "sqlite.org/lang_createtrigger.html (WHEN)")
        con.close()

        # P12 DROP COLUMN fails when a trigger references the column
        _, con = fresh_db(tmp, "p12.db")
        try:
            con.execute("ALTER TABLE items DROP COLUMN qty")
            outcome = "succeeded"
        except sqlite3.Error as exc:
            outcome = f"error: {exc}"
        record("P12", "ALTER TABLE DROP COLUMN on a column referenced by a capture trigger",
               outcome, "sqlite.org/lang_altertable.html (DROP COLUMN)")
        con.close()

        # P13 RENAME COLUMN rewrites trigger bodies
        _, con = fresh_db(tmp, "p13.db")
        con.execute("ALTER TABLE items RENAME COLUMN qty TO quantity")
        body = con.execute("SELECT sql FROM sqlite_master WHERE name = '_cf_items_ai'").fetchone()[0]
        record("P13", "RENAME COLUMN rewrites column references inside trigger bodies",
               {"new_name_in_body": "NEW.quantity" in body, "json_key_unchanged": "'qty'" in body},
               "sqlite.org/lang_altertable.html (RENAME COLUMN)")
        con.close()

        # P14 AUTOINCREMENT avoids sequence reuse after compaction
        for ddl, label in (("INTEGER PRIMARY KEY", "rowid"), ("INTEGER PRIMARY KEY AUTOINCREMENT", "autoincrement")):
            con = connect(":memory:")
            con.execute(f"CREATE TABLE log(seq {ddl}, v TEXT)")
            con.executemany("INSERT INTO log(v) VALUES (?)", [("a",), ("b",), ("c",)])
            con.execute("DELETE FROM log WHERE seq >= 2")  # compaction of the newest entries
            con.execute("INSERT INTO log(v) VALUES ('d')")
            new_seq = con.execute("SELECT max(seq) FROM log").fetchone()[0]
            record(f"P14-{label}", f"Next sequence after deleting the newest entries ({label})",
                   new_seq, "sqlite.org/autoinc.html")
            con.close()

        # P16 quote() as a portable encoding: storage classes and REAL round-trip
        con = connect(":memory:")
        reals = [0.1, 1/3, 1e-300, 123456789.123456789, -2.5e17]
        roundtrip_ok = all(
            con.execute(f"SELECT {con.execute('SELECT quote(?)', (r,)).fetchone()[0]}").fetchone()[0] == r
            for r in reals)
        sample = con.execute("SELECT quote(1), quote('1'), quote(x'00ff'), quote(NULL), quote('it''s')").fetchone()
        record("P16", "quote() keeps storage classes distinct; REAL values round-trip exactly on this build",
               {"literals": list(sample), "real_roundtrip_exact": roundtrip_ok},
               "sqlite.org/lang_corefunc.html (quote); relevant to ADR-0012 option 2")
        con.close()

        # P15 indicative overhead only (host machine, not a benchmark)
        def timed(with_triggers, run):
            path = os.path.join(tmp, f"p15_{with_triggers}_{run}.db")
            con = connect(path)
            con.executescript(CHANGE_LOG)
            con.execute("CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, qty INTEGER NOT NULL DEFAULT 0)")
            if with_triggers:
                install_item_triggers(con)
            rows = [(i, f"n{i}", i) for i in range(20000)]
            start = time.perf_counter()
            con.execute("BEGIN")
            con.executemany("INSERT INTO items(id, name, qty) VALUES (?, ?, ?)", rows)
            con.execute("COMMIT")
            elapsed = time.perf_counter() - start
            con.close()
            return elapsed

        base = min(timed(False, i) for i in range(3))
        trig = min(timed(True, i) for i in range(3))
        record("P15", "Indicative only: 20,000 inserts in one transaction, triggers off vs on (best of 3)",
               {"no_triggers_s": round(base, 4), "triggers_s": round(trig, 4), "ratio": round(trig / base, 2)},
               "host-only smoke measurement; NOT a benchmark (see docs/specs/performance-and-benchmarks.md)")


if __name__ == "__main__":
    main()
