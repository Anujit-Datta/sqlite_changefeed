# Configuration format

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-008, FR-011, FR-012, FR-014, FR-034 |

## 1. File

`changefeed.yaml` at the project root (name proposed), committed to version
control. The same model can be built in Dart code for apps that prefer not to
use a file; the CLI generates both forms.

## 2. Example

```yaml
# changefeed.yaml
version: 1                    # configuration format version

databases:
  - id: main                  # stable identifier used by the CLI and diagnostics
    wrapper: sqflite          # detected by `inspect`, confirmed by the user
    tables:
      sales:
        payload: after        # keys | after | full (FR-011)
      sale_items:
        payload: after
        exclude_columns: [internal_note]
      customers:
        payload: keys         # minimise copied personal data (SEC-004)
    options:
      max_value_bytes: 65536  # larger values are replaced by a marker (FR-012)
      blob_encoding: hex      # see ADR-0012
      skip_noop_updates: false
      record_timestamp: false
      rowid_tables: []        # explicit opt-in for tables without a PK (FR-008)
```

## 3. Validation rules

| Rule | Error code |
|---|---|
| Unknown keys are errors, not warnings | `config.unknown_key` |
| Each table must exist in the live schema at install time | `config.unknown_table` |
| Excluded columns must exist and must not be key columns | `config.bad_exclusion` |
| A table without a primary key must be listed in `rowid_tables` | `config.no_primary_key` |
| Views, virtual tables and `sqlite_` tables cannot be configured | `config.unsupported_object` |
| `version` must be supported by the running library | `config.unsupported_version` |

## 4. Open questions

| ID | Question |
|---|---|
| Q-07 | Should configuration support pattern rules (for example "all tables except")? Proposal: not in P0, to keep monitoring explicit. |
| Q-08 | Should the runtime read `changefeed.yaml` as an asset, or should the CLI generate Dart code from it? Proposal: generate Dart, so the app has no YAML parsing dependency at runtime. |
