# Observability and diagnostics

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | FR-010, FR-013, FR-021, FR-035, SEC-003 |

## 1. Principles

- Diagnostics distinguish **detected**, **inferred**, **configured** and
  **unknown** facts.
- No row values appear in diagnostics or logs by default (SEC-003).
- Every check has a stable ID so CI can allow-list known exceptions.

## 2. Checks (initial list)

| ID | Check | Severity when failing |
|---|---|---|
| DX-001 | Product tables exist and `schema_version` is supported | Error |
| DX-002 | Every configured table exists and has a primary key (or rowid opt-in) | Error |
| DX-003 | Every configured table has exactly its three expected triggers | Error |
| DX-004 | Trigger fingerprints match (no outdated or edited triggers) | Error |
| DX-005 | Column signature matches live columns (no schema drift) | Error |
| DX-006 | No foreign objects use the `_cf_` prefix | Error |
| DX-007 | `recursive_triggers` state on adapter connections, with the REPLACE implication (FR-013) | Warning |
| DX-008 | Unmonitored tables listed, with reason (excluded object, not configured) | Info |
| DX-009 | Required SQL features detected on this SQLite (COMP-010) | Error |
| DX-010 | Unacknowledged event count and age above configured thresholds (FR-018) | Warning |
| DX-011 | Suppression flag is clear outside a transaction (FR-024) | Error |
| DX-012 | Code integration found (CLI only): adapter attached at every detected opening site | Warning |

## 3. Status report

`status` and `Changefeed.status()` report: total events, unacknowledged
events per consumer, oldest unacknowledged sequence and (if timestamps are
enabled) its age, product schema and format versions, SQLite version, journal
mode.

## 4. Logging

The library emits structured diagnostic records through an optional callback
supplied by the app (no logging dependency in the core, NFR-013). Records
contain codes, table names and counts only.
