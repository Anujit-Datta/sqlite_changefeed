# Error model

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-008, FR-010, FR-015, FR-031, FR-036, SEC-003 |

## 1. Library errors

All library errors extend one sealed base class and carry a stable code:

```dart
sealed class ChangefeedException implements Exception {
  String get code;      // stable, documented, e.g. 'install.name_conflict'
  String get message;   // human-readable, never contains row values
}
```

| Code | Raised when | Retryable |
|---|---|---|
| `config.*` | Configuration is invalid (see configuration format) | No |
| `schema.no_primary_key` | Table without a PK and without rowid opt-in | No |
| `schema.unsupported_object` | View, virtual table or internal table requested | No |
| `schema.newer_product_version` | Database was set up by a newer library version | No |
| `install.name_conflict` | A non-owned object uses a reserved `_cf_` name | No |
| `install.failed` | Install transaction failed; previous state kept | Depends on cause |
| `sqlite.busy` | `SQLITE_BUSY` during a product operation | Yes |
| `sqlite.feature_missing` | Required SQL feature not available on this SQLite | No |
| `adapter.capability_missing` | Adapter cannot provide a required capability | No |
| `read.cursor_ahead` | Cursor greater than the highest issued sequence | No |

Wrapper exceptions are wrapped with the original as `cause`, never swallowed.

## 2. CLI exit codes

| Code | Meaning |
|---|---|
| 0 | Success, nothing to report |
| 1 | Checks completed and found problems (`doctor` failures) |
| 2 | Usage error (bad flags or arguments) |
| 3 | Answers required (`--json` mode, unresolved questions) |
| 4 | Project or database state changed since the plan was made |
| 5 | Apply failed and changes were rolled back |
| 6 | Apply failed and rollback was incomplete (manual action required; details in output) |
| 70 | Internal error (bug) |

Codes are part of the CLI's public contract (FR-036) and change only with a
major version.
