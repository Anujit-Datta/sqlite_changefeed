# Schema and migrations

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-006, FR-020 to FR-023, NFR-004 |
| **Related** | [ADR-0007](../adr/0007-trigger-lifecycle.md) |

Two kinds of schema change matter: changes to the **product's own** tables
(when `sqlite_changefeed` itself is upgraded) and changes to the
**application's** monitored tables (the app's migrations).

## 1. Product schema versioning

- `_cf_meta` stores `schema_version` (product tables) and `format_version`
  (payload encoding).
- Each product release that changes product tables ships an ordered list of
  upgrade steps. Install runs the missing steps and regenerates triggers in
  **one transaction**, then updates `schema_version` (FR-020).
- A database with a **newer** `schema_version` than the running library is
  refused with a typed error, never downgraded silently.
- The product does not use `PRAGMA user_version`, which belongs to the
  application (sqflite uses it for its own `version` parameter).
- Upgrade steps must use only SQL available on SQLite 3.9 (COMP-010); for
  example, they must not use `ALTER TABLE ... DROP COLUMN` (3.35.0).

## 2. Application migrations

Evidence from the host probe:

- **P12:** `ALTER TABLE items DROP COLUMN qty` failed with
  `error in trigger _cf_items_ai after drop column: no such column: NEW.qty`.
  A capture trigger blocks dropping a column it references.
- **P13:** `RENAME COLUMN qty TO quantity` rewrote `NEW.qty` to
  `NEW.quantity` inside the trigger, but the payload key string `'qty'` stayed.
  Events would carry the old column name until triggers are regenerated.
- Tables rebuilt with the common "create new table, copy, drop old, rename"
  pattern lose their triggers when the old table is dropped (triggers "are
  automatically dropped when the table that they are associated with ... is
  dropped", sqlite.org).

### 2.1 Proposed migration helper

```dart
// Inside sqflite's onUpgrade (already wrapped in a transaction by sqflite).
onUpgrade: (db, oldVersion, newVersion) async {
  await changefeed.migrate(db, () async {
    await db.execute('ALTER TABLE sales ADD COLUMN currency TEXT');
    await db.execute('CREATE TABLE refunds(id INTEGER PRIMARY KEY, sale_id INTEGER)');
  });
},
```

`migrate`:

1. Drops product triggers on monitored tables (inside the caller's transaction).
2. Runs the app's migration callback.
3. Re-reads the schema, applies configuration (including tables newly
   matched by configuration rules), regenerates triggers, and updates
   fingerprints and column signatures.
4. Fails the whole transaction if any configured table cannot be monitored,
   unless configuration marks that table as optional.

Because all steps run in one transaction, a failed migration leaves the
previous schema and triggers intact.

### 2.2 Writes during a migration

Writes made by the migration itself between steps 1 and 3 (for example data
backfills) are **not** captured. This is usually desired, because the server
performs its own migration, but it must be explicit: `migrate` takes an
option to capture or skip migration writes, default **skip**, and the decision
is recorded as an open question for owner review (Q-06).

### 2.3 Detecting drift without the helper

If an app migrates without the helper, verification (FR-021) reports
`schema_drift` for tables whose columns differ from the stored signature and
`missing` for tables whose triggers were dropped. `doctor` exits non-zero.
At runtime, `ensureInstalled()` can repair drift when the app calls it at
start-up, but writes made between the migration and the repair are **not**
captured; documentation will say so plainly.

## 3. New tables

New tables are monitored only if configuration includes them, either by name
or by an explicit rule (for example, "all tables except ..."). The default
proposal is **explicit names only**, so that adding a table never starts
copying data into the log without a reviewed configuration change.

## 4. Uninstall

Uninstall drops product triggers, then (only with an explicit option) the
product tables. Dropping `_cf_changes` deletes unacknowledged events; the CLI
and API require a separate confirmation for that step (FR-022).
