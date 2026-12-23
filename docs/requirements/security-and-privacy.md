# Security and privacy requirements

| | |
|---|---|
| **Status** | All requirements `approved` (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

## 1. Threat model (summary)

`sqlite_changefeed` runs inside the application process (library) or on a
developer machine or CI runner (CLI). It does not run a server and does not
open network connections.

| Asset | Where it lives | Threat | Main mitigations |
|---|---|---|---|
| Row data copied into the change log | The application's database file | Longer retention or wider exposure of personal data than the app intends | Payload policies, column exclusion, acknowledgement and compaction (SEC-004, SEC-005) |
| Application source code and schema | Developer machine, CI | Leaked through reports or uploads | No network use; reports exclude source text by default (SEC-001, SEC-008) |
| Database integrity | Device | Malformed identifiers or generated SQL damaging the schema | Identifier validation and quoting, transactional install (SEC-006, FR-020) |
| Developer machine | CLI | Command injection through project values | No shell command construction from project data (SEC-007) |

**Out of scope:** an attacker who already has write access to the device's
application sandbox or the database file can modify the change log directly.
The change log has the same protection as the database it lives in, including
encryption when the app uses SQLCipher (SEC-010, unverified).

## 2. Requirements

| ID | Title | Priority | Description | Acceptance criteria | Verification |
|---|---|---|---|---|---|
| SEC-001 | No network access | P0 | Neither the library nor the CLI sends data over a network. | No package depends on an HTTP client; the CLI makes no network calls during any command. | Dependency review; CLI test run with network disabled |
| SEC-002 | No telemetry | P0 | No telemetry, analytics or crash reporting is included. | Code review; documented in README. | Review |
| SEC-003 | No payload logging by default | P0 | Logs and diagnostics never contain row values unless the user explicitly enables a debug option that is documented as sensitive. | Diagnostics tests assert that fixture values never appear in output. | Tests |
| SEC-004 | Column exclusion | P0 | Users can exclude columns from all payloads per table (FR-011). | Excluded values never reach the change log. | Integration tests |
| SEC-005 | Explicit retention | P0 | Retention behaviour is explicit and documented: what is kept, until when, and how to delete it. | README and API docs describe retention; compaction deletes acknowledged payloads. | Review; FR-017 tests |
| SEC-006 | Identifier validation and quoting | P0 | Every table and column name used in generated SQL is validated against the live schema and quoted; values are bound, never concatenated, in runtime queries. | Fuzz tests with hostile identifiers (quotes, brackets, Unicode) produce correct SQL or a clear error. | Unit and fuzz tests |
| SEC-007 | No shell construction | P0 | The CLI never builds shell commands from project values. | Code review; static check for `Process.run` with interpolated arguments. | Review |
| SEC-008 | Safe reports and backups | P0 | Inspection reports include file paths and line numbers but not source code or database contents by default; backups stay inside the project directory and are listed in the output. | Fixture tests check report content. | Tests |
| SEC-009 | Documented threat model | P0 | This threat model is kept current and linked from SECURITY.md. | Reviewed at each release. | Release checklist |
| SEC-010 | Encryption parity | Deferred | When the database is encrypted (SQLCipher), the change log is protected by the same encryption because it is stored in the same file. | Encryption tests (COMP-008). | Deferred |

## 3. Privacy notes for app developers

The product's documentation will tell app developers that:

1. The change log may contain copies of personal data from monitored tables.
2. Data deleted from an application table can still exist in unacknowledged
   events until they are compacted.
3. Using the `keys` payload policy or excluding columns reduces what is copied.
4. Their privacy policy and data-deletion process should account for the log.

These are statements about the product's behaviour, not legal advice.
