# Glossary

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

| Term | Meaning in this project |
|---|---|
| **Acknowledge** | Mark events up to a sequence number as processed by a consumer, so they may be compacted. |
| **Adapter** | Package that connects the core to one SQLite wrapper (for example sqflite) and owns that wrapper's connection and transaction details. |
| **After-image** | The values of a row after a change. Present for insert and update events under the `after` and `full` policies. |
| **Before-image** | The values of a row before a change. Present for update and delete events under the `full` policy. |
| **Capture** | Recording a committed row change as an event, inside the same transaction, using triggers. |
| **Change event** | One record in the change log describing one row change: sequence, table, operation, key, optional payload. |
| **Change log** | The product-owned table (`_cf_changes`, proposed) that stores change events in the application database. |
| **Compaction** | Deleting acknowledged events from the change log. |
| **Conformance suite** | Shared tests every adapter must pass before it is called supported. |
| **Consumer** | Code that reads events, for example an upload worker. |
| **Cursor** | The highest sequence number a consumer has processed. |
| **Fingerprint** | Hash of a generated trigger definition, stored in metadata to detect drift. |
| **Monitored table** | A table that has capture triggers installed according to configuration. |
| **Payload policy** | Per-table setting (`keys`, `after`, `full`) that decides what an event contains. |
| **Remote apply** | Writing changes that came from elsewhere without capturing them again (FR-024). |
| **Sequence** | Strictly increasing, never-reused event number (FR-005). |
| **Schema drift** | Difference between a table's current columns and the triggers generated for it. |
| **Wrapper** | A Dart package that gives access to SQLite, such as sqflite, `package:sqlite3` or Drift. |
| **WITHOUT ROWID table** | A SQLite table stored as a clustered index on its primary key, without a rowid. |
| **WAL** | Write-ahead logging, a SQLite journal mode that lets readers proceed while one writer writes. |
