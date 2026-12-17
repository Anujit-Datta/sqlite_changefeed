# M0 trigger probe: results

> **Status:** evidence for the M0 specification review. Non-production.
> **Scope of validity:** the host SQLite build listed below only. These results
> do **not** establish behaviour on Android, iOS, sqflite, `package:sqlite3` or
> Drift. Those combinations are compatibility tasks for M1
> (see [`docs/requirements/compatibility-matrix.md`](../../docs/requirements/compatibility-matrix.md)).

## How to reproduce

```bash
python3 -I experiments/m0-trigger-probe/probe.py
```

The script needs only the Python standard library and uses temporary files.

## Environment of the recorded run

| Item | Value |
|---|---|
| Date | 2026-12-17 |
| SQLite library | 3.45.1 (linked into Python's `sqlite3` module) |
| Python | 3.13.18 |
| OS | Linux x86_64 (glibc 2.39), cloud development container |

## Summary

| ID | Question | Observed | Design consequence |
|---|---|---|---|
| P01 | Do AFTER row triggers capture INSERT, UPDATE and DELETE? | Yes: `I, U, D` | Trigger capture is viable (ADR-0002). |
| P02 | Does a rolled-back transaction leave an event? | No rows, no events | Atomicity comes from SQLite itself (FR-004). |
| P03 | Does `ROLLBACK TO` a savepoint remove only that savepoint's events? | Only the outer insert's event remains | Savepoints are safe without extra work. |
| P04 | Does `INSERT OR REPLACE` emit a delete event for the row it replaces? | Only with `recursive_triggers=ON` | Silent loss risk; see FR-013 and ADR-0004. |
| P05 | Is an UPSERT captured? | `I` then `U` | No special handling needed. |
| P06 | Are `WITHOUT ROWID` tables with composite keys captured? | Yes | Triggers cover a case the update hook does not. |
| P07 | Does `DELETE` without `WHERE` emit per-row events when triggers exist? | 5 of 5 rows | Truncate optimization is not a capture risk. |
| P08 | Is a write from a second connection captured? | Yes | Persistent triggers observe writes outside app code. |
| P09 | Is a TEMP trigger visible to another connection? | No | Capture triggers must be persistent, not TEMP (ADR-0007). |
| P10 | Can `json_object()` hold a BLOB? | Error: `JSON cannot hold BLOB values`; `hex()` works | BLOB columns need an explicit encoding (FR-012). |
| P11 | Does an UPDATE that changes nothing fire the trigger? | Yes, unless a `WHEN` clause filters it | No-op filtering is a design choice (FR-014). |
| P12 | Can a column referenced by a capture trigger be dropped? | No: the `DROP COLUMN` fails | Migrations must drop and regenerate triggers (spec: schema-and-migrations). |
| P13 | Does `RENAME COLUMN` update trigger bodies? | Column reference yes, JSON key string no | Payload keys drift after a rename; triggers must be regenerated. |
| P14 | Can sequence numbers be reused after compaction? | Plain rowid: yes (`2`); `AUTOINCREMENT`: no (`4`) | Change log uses `AUTOINCREMENT` (ADR-0005). |
| P15 | What does capture cost? (indicative only) | about 4x slower for 20,000 full-snapshot inserts (4.1x and 4.3x in two runs) | A real benchmark is required before any performance claim. |
| P16 | Does `quote()` keep storage classes apart, and do REAL values round-trip? | `1`, `'1'`, `X'00FF'`, `NULL` are distinct; five REAL values round-tripped exactly | Supports the portable encoding option in ADR-0012, on this build only. |

## Notes on individual probes

- **P04.** This matches the SQLite documentation for the REPLACE conflict
  resolution: delete triggers fire for replaced rows only when recursive
  triggers are enabled. It is the most important finding of this probe,
  because an application using `INSERT OR REPLACE` with a secondary `UNIQUE`
  constraint can lose a delete event without any error.
- **P09.** The probe also showed that even a TEMP trigger may not use a
  schema-qualified table name inside its body (`main._cf_changes` was rejected
  with "qualified table names are not allowed on INSERT, UPDATE, and DELETE
  statements within triggers").
- **P12.** The error was `error in trigger _cf_items_ai after drop column: no
  such column: NEW.qty`. Note that `ALTER TABLE ... DROP COLUMN` requires
  SQLite 3.35.0 or later, which some Android releases do not ship.
- **P15.** One machine, one table shape, best of three repetitions per run, full JSON
  after-image payloads. It shows that overhead is not negligible. It is not a
  benchmark and must not be quoted as a performance figure.

## Raw output

```text
SQLite version: 3.45.1
Python: 3.13.18  Platform: Linux-6.18.44-fc-v2771-x86_64-with-glibc2.39

[P01] AFTER INSERT/UPDATE/DELETE triggers capture each row change
    observed: ['I', 'U', 'D']
    reference: sqlite.org/lang_createtrigger.html

[P02] Rolled-back transaction leaves neither row nor event
    observed: {'rows': 0, 'events': 0}
    reference: sqlite.org/lang_transaction.html

[P03] ROLLBACK TO savepoint removes only that savepoint's events
    observed: ['[1]']
    reference: sqlite.org/lang_savepoint.html

[P04-OFF] INSERT OR REPLACE deleting a conflicting row, recursive_triggers=OFF
    observed: [('I', '[1]'), ('I', '[2]')]
    reference: sqlite.org/lang_conflict.html (REPLACE)

[P04-ON] INSERT OR REPLACE deleting a conflicting row, recursive_triggers=ON
    observed: [('I', '[1]'), ('D', '[1]'), ('I', '[2]')]
    reference: sqlite.org/lang_conflict.html (REPLACE)

[P05] UPSERT (ON CONFLICT DO UPDATE) is captured as I then U
    observed: ['I', 'U']
    reference: sqlite.org/lang_upsert.html

[P06] WITHOUT ROWID table with composite key is captured by triggers
    observed: [('stock', 'I', '["dhaka","kbd"]'), ('stock', 'U', '["dhaka","kbd"]')]
    reference: sqlite.org/withoutrowid.html; contrast c3ref/update_hook.html

[P07] DELETE without WHERE on a table with triggers emits one event per row
    observed: 5
    reference: sqlite.org/lang_delete.html (truncate optimization)

[P08] Write through a second connection (no app code involved) is captured
    observed: ['[7]']
    reference: persistent triggers are part of the schema (lang_createtrigger.html)

[P09] TEMP trigger fires only for the connection that created it
    observed: ['[2]']
    reference: sqlite.org/lang_createtrigger.html (TEMP triggers)

[P10] json_object() rejects a plain BLOB; hex() encoding works
    observed: {'raw_blob': 'error: JSON cannot hold BLOB values', 'hex_encoded': '{"b":"00FF"}'}
    reference: sqlite.org/json1.html (json_object)

[P11] UPDATE that changes nothing fires the trigger unless a WHEN clause filters it
    observed: {'unfiltered_events': 1, 'filtered_events': 0}
    reference: sqlite.org/lang_createtrigger.html (WHEN)

[P12] ALTER TABLE DROP COLUMN on a column referenced by a capture trigger
    observed: error: error in trigger _cf_items_ai after drop column: no such column: NEW.qty
    reference: sqlite.org/lang_altertable.html (DROP COLUMN)

[P13] RENAME COLUMN rewrites column references inside trigger bodies
    observed: {'new_name_in_body': True, 'json_key_unchanged': True}
    reference: sqlite.org/lang_altertable.html (RENAME COLUMN)

[P14-rowid] Next sequence after deleting the newest entries (rowid)
    observed: 2
    reference: sqlite.org/autoinc.html

[P14-autoincrement] Next sequence after deleting the newest entries (autoincrement)
    observed: 4
    reference: sqlite.org/autoinc.html

[P16] quote() keeps storage classes distinct; REAL values round-trip exactly on this build
    observed: {'literals': ['1', "'1'", "X'00FF'", 'NULL', "'it''s'"], 'real_roundtrip_exact': True}
    reference: sqlite.org/lang_corefunc.html (quote); relevant to ADR-0012 option 2

[P15] Indicative only: 20,000 inserts in one transaction, triggers off vs on (best of 3)
    observed: {'no_triggers_s': 0.0235, 'triggers_s': 0.1015, 'ratio': 4.33}
    reference: host-only smoke measurement; NOT a benchmark (see docs/specs/performance-and-benchmarks.md)

```
