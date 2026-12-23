# Change event model

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-001 to FR-008, FR-011, FR-012, FR-016, FR-024, FR-025 |
| **Related** | [ADR-0003](../adr/0003-event-payload-policy.md), [ADR-0004](../adr/0004-row-identity-and-keys.md), [ADR-0005](../adr/0005-change-log-schema-and-retention.md), [ADR-0012](../adr/0012-value-encoding-in-triggers.md) |

## 1. What an event means

The change log is a **mutation log**: each event records one row change that
was committed, in commit order. It is **not** a latest-state snapshot. A
consumer that applies all events in sequence order reproduces every committed
intermediate state of the monitored rows, subject to the payload policy:

- With `keys`, an event says *which* row changed and how (insert, update,
  delete). A consumer must read the current row to learn its values, so
  intermediate states are **not** recoverable. `keys` events are therefore
  also usable as **latest-state invalidation signals**.
- With `after` (proposed default), insert and update events carry the new
  values, so every intermediate state is recoverable from the log alone.
- With `full`, update and delete events also carry the old values.

The product does not promise that reading the table later reconstructs
intermediate changes (charter Section 5.2).

## 2. Logical event

| Field | Type (Dart) | Present | Description |
|---|---|---|---|
| `sequence` | `int` | Always | Strictly increasing, never reused (FR-005). |
| `table` | `String` | Always | Monitored table name as declared in the schema. |
| `operation` | `ChangeOperation` (`insert`, `update`, `delete`) | Always | Kind of row change. |
| `key` | `List<Object?>` | Always | Primary-key values in declared key order. For delete, the deleted row's key. For update, the key **after** the update. |
| `previousKey` | `List<Object?>?` | Update only, when the key changed | Key before the update. Lets consumers handle key changes explicitly. |
| `newValues` | `Map<String, Object?>?` | Insert and update with `after` or `full` | New column values, excluding excluded columns. |
| `oldValues` | `Map<String, Object?>?` | Update and delete with `full` | Old column values, excluding excluded columns. |
| `recordedAt` | `DateTime?` | When enabled | Device wall-clock time at capture. **Informational only**: device clocks are unreliable and must not be used for ordering. |
| `group` | `int?` | P1 (FR-025) | Transaction group identifier. |
| `formatVersion` | `int` | Always | Payload encoding version from metadata (FR-006). |

Values keep SQLite storage classes: `int`, `double`, `String`, `Uint8List`
(BLOB, see FR-012) and `null`. Values above the configured size limit are
replaced by a `ValueOmitted` marker with the original byte length.

## 3. Physical row (proposed)

```sql
CREATE TABLE IF NOT EXISTS _cf_changes (
  seq      INTEGER PRIMARY KEY AUTOINCREMENT,
  tbl      TEXT    NOT NULL,
  op       TEXT    NOT NULL CHECK (op IN ('I', 'U', 'D')),
  pk       TEXT    NOT NULL,   -- encoded key, see ADR-0012
  old_pk   TEXT,               -- encoded previous key, update only, when changed
  new_row  TEXT,               -- encoded after-image or NULL
  old_row  TEXT,               -- encoded before-image or NULL
  ts       TEXT                -- optional wall-clock time, informational
);
```

The text encoding of `pk`, `new_row` and `old_row` is decided in ADR-0012
(JSON through `json_object` versus a portable SQL-literal encoding). Consumers
should use the Dart API, which decodes either encoding into the logical event
above; the raw table layout is not a public contract before 1.0.

## 4. Wire format for consumers

For sending events to a backend, the core provides a stable JSON form
(`ChangeEvent.toJson`), versioned independently of the internal encoding:

```json
{
  "v": 1,
  "seq": 1042,
  "table": "sales",
  "op": "update",
  "key": [981],
  "new": {"id": 981, "total": 1200, "status": "paid"},
  "old": null
}
```

BLOB values are represented in the wire form as base64 strings with a type
tag. The exact JSON schema is published with the first implementation and
validated in tests (FR-006).

## 5. Ordering and grouping

- Events are ordered by `sequence`. Because SQLite allows one write
  transaction at a time per database file, sequence order equals commit order
  across all connections ([transaction and concurrency](transaction-and-concurrency.md)).
- Within one statement that changes several rows, the order of events follows
  the order in which SQLite visits rows. Consumers must not depend on it.
- Transaction grouping (FR-025) is P1 and needs research: SQLite does not
  expose a transaction identifier to triggers.

## 6. Edge cases

| Case | Behaviour | Evidence |
|---|---|---|
| UPDATE that changes no value | Event recorded unless no-op filtering is on (FR-014) | Host probe P11 |
| UPSERT `DO UPDATE` path | `update` event | Host probe P05 |
| `INSERT OR REPLACE` removing a conflicting row | `delete` event only with recursive triggers on | Host probe P04, FR-013 |
| Primary key changed by UPDATE | `update` with `key` (new) and `previousKey` (old) | To be tested in M1 |
| BLOB column with `json_object` encoding | Capture would abort the write unless encoded | Host probe P10, FR-012 |
| Column renamed after install | Payload key names stay stale until triggers are regenerated | Host probe P13, FR-023 |
