# SQLite trigger design

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17, updated 2026-12-28 for ADR-0012 |
| **Requirements** | FR-001 to FR-015, FR-020 to FR-024, SEC-006 |
| **Related** | [ADR-0002](../adr/0002-trigger-based-capture.md), [ADR-0007](../adr/0007-trigger-lifecycle.md), [ADR-0012](../adr/0012-value-encoding-in-triggers.md) |

## 1. Facts this design relies on

| Fact | Source |
|---|---|
| SQLite supports only `FOR EACH ROW` triggers. | sqlite.org, CREATE TRIGGER |
| `NEW` is valid for INSERT and UPDATE, `OLD` for UPDATE and DELETE. | sqlite.org, CREATE TRIGGER |
| BEFORE/AFTER triggers work only on ordinary tables; INSTEAD OF only on views. | sqlite.org, CREATE TRIGGER |
| If a BEFORE trigger modifies a row, results are undefined; "programmers are encouraged to prefer AFTER triggers". | sqlite.org, CREATE TRIGGER |
| Statements inside a trigger must use unqualified table names, and (non-TEMP) may only touch tables in the same database. | sqlite.org, CREATE TRIGGER; host probe P09 |
| Triggers are dropped automatically with their table. | sqlite.org, CREATE TRIGGER |
| A TEMP trigger on a main-database table fires only for the connection that created it. | sqlite.org, CREATE TRIGGER; host probe P09 |
| REPLACE conflict deletions fire delete triggers only with recursive triggers enabled. | sqlite.org, ON CONFLICT; host probe P04 |
| The truncate optimization is not used when the table has triggers. | sqlite.org, DELETE |
| `UPDATE OF col` with an unknown column name is silently ignored. | sqlite.org, CREATE TRIGGER |

## 2. Product-owned objects

All names start with the reserved prefix `_cf_` (FR-015).

| Object | Purpose |
|---|---|
| `_cf_changes` | Change log ([change event model](change-event-model.md)) |
| `_cf_meta` | Key/value metadata: product schema version, payload format version, installed product version |
| `_cf_tables` | One row per monitored table: name, payload policy, excluded columns, trigger fingerprints, column signature, installed time |
| `_cf_context` | Single-row table holding transaction-scoped flags such as remote-apply suppression (FR-024) |
| `_cf_cursors` | One row per named consumer: last acknowledged sequence (FR-017) |
| `_cf_<table>_ai`, `_cf_<table>_au`, `_cf_<table>_ad` | AFTER INSERT, UPDATE, DELETE triggers per monitored table |
| `_cf_img_<table>` | Row images for `after` and `full` payloads: `seq` plus one typeless column per captured column, so values keep their exact storage class and value ([ADR-0012](../adr/0012-value-encoding-in-triggers.md)) |

Trigger names longer than a safe limit, or table names with characters that
need quoting, use a deterministic short hash of the table name instead of the
raw name (for example `_cf_t3f9a1c2_ai`); `_cf_tables` maps hash to table.

## 3. Trigger templates (illustrative)

The examples use the encoding accepted in
[ADR-0012](../adr/0012-value-encoding-in-triggers.md) (decision D-17): keys
as `quote()` text in `_cf_changes.pk`, and row images as native values in a
typeless shadow table. They are for a table
`sales(id INTEGER PRIMARY KEY, total INTEGER, note TEXT)` with policy
`after`. The real generator quotes every identifier and derives column lists
from the live schema; composite keys join the `quote()` literals with `,`.

```sql
CREATE TABLE "_cf_img_sales"(seq INTEGER PRIMARY KEY, "id", "total", "note");

CREATE TRIGGER "_cf_sales_ai" AFTER INSERT ON "sales"
WHEN (SELECT suppress FROM "_cf_context" WHERE id = 1) = 0
BEGIN
  INSERT INTO "_cf_changes"(tbl, op, pk) VALUES ('sales', 'I', quote(NEW."id"));
  INSERT INTO "_cf_img_sales" VALUES (last_insert_rowid(), NEW."id", NEW."total", NEW."note");
END;

CREATE TRIGGER "_cf_sales_au" AFTER UPDATE ON "sales"
WHEN (SELECT suppress FROM "_cf_context" WHERE id = 1) = 0
BEGIN
  INSERT INTO "_cf_changes"(tbl, op, pk, old_pk)
  VALUES ('sales', 'U', quote(NEW."id"),
          CASE WHEN OLD."id" IS NOT NEW."id" THEN quote(OLD."id") END);
  INSERT INTO "_cf_img_sales" VALUES (last_insert_rowid(), NEW."id", NEW."total", NEW."note");
END;

CREATE TRIGGER "_cf_sales_ad" AFTER DELETE ON "sales"
WHEN (SELECT suppress FROM "_cf_context" WHERE id = 1) = 0
BEGIN
  INSERT INTO "_cf_changes"(tbl, op, pk) VALUES ('sales', 'D', quote(OLD."id"));
END;
```

Inside a trigger, `last_insert_rowid()` returns the `seq` of the change-log
row the trigger just inserted (M1 probe V04 confirmed this on every target).
The `full` policy also records a before-image for UPDATE and DELETE; its
table layout is specified with the generator in M2.

Rules for the generator:

1. **AFTER triggers only.** No BEFORE triggers (undefined behaviour above).
2. **No `UPDATE OF` column lists** for capture, because unknown names are
   silently ignored and a typo would silently stop capture.
3. **Identifiers** come only from the live schema and are double-quoted with
   embedded quotes doubled (SEC-006). Table names inside string literals use
   single quotes with embedded quotes doubled.
4. **Only `_cf_` tables are written** by product triggers, so product triggers
   never fire other product triggers or application triggers.
5. **Excluded columns** are omitted from payload expressions. They can still
   appear in the key if they are key columns; excluding a key column is an
   error.
6. **No-op filtering** (FR-014), when enabled, adds
   `AND (OLD."c1" IS NOT NEW."c1" OR ...)` to the UPDATE trigger's WHEN clause
   over the captured columns.
7. **SQL features** are limited to those available in SQLite 3.9 unless the
   adapter has detected more (COMP-010).

## 4. Suppression for remote apply (FR-024)

`_cf_context` has exactly one row (`id = 1`). A remote-apply scope runs inside
the caller's write transaction:

```sql
UPDATE "_cf_context" SET suppress = 1 WHERE id = 1;
-- apply remote changes
UPDATE "_cf_context" SET suppress = 0 WHERE id = 1;
```

Because SQLite permits one write transaction at a time, no other connection
can write while the flag is set, and a rollback restores the flag to `0`
together with the applied rows. **Assumption to validate in M1 (R-10):** no
supported wrapper commits part of a transaction early, and the scope always
clears the flag on error before the transaction commits.

## 5. Interaction with application triggers and settings

| Situation | Behaviour | Status |
|---|---|---|
| App trigger on a monitored table writes to another monitored table | Those writes fire that table's capture triggers and are captured | Assumption; conformance test in M1 |
| App enables `recursive_triggers` | Product triggers do not write to monitored tables, so no recursion is introduced | Design rule 4 |
| Adapter enables `recursive_triggers` to close the REPLACE gap (FR-013) | App triggers that write to their own table could start to recurse | Risk R-06; owner decision D-04 (2026-12-23): on by default, with an opt-out |
| App uses TEMP triggers | Unaffected | — |
| App drops and recreates a monitored table | Capture triggers are dropped with the table; verification reports the table as not monitored | FR-021 |

## 6. Verification

`_cf_tables` stores, per table, a SHA-256 fingerprint of each generated
trigger definition (normalised whitespace) and a column signature (names,
declared types, key positions). Verification compares:

1. Expected triggers (from configuration and live schema) with
   `SELECT name, sql FROM sqlite_master WHERE type = 'trigger' AND name LIKE '\_cf\_%' ESCAPE '\'`.
2. Stored column signatures with the live columns.

It reports `missing`, `extra`, `outdated` (fingerprint mismatch) and
`schema_drift` findings separately (FR-021).
