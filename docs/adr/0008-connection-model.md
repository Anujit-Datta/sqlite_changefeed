# ADR-0008: Single versus multiple database connections

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-004, FR-005, FR-013, FR-019, FR-024

## Context

The charter asks whether the initial core supports one or multiple database
connections. Persistent triggers live in the database file, so **capture**
works for any connection or process (host probe P08). What differs between
connections is (a) per-connection settings such as `recursive_triggers`, and
(b) in-process change signals.

`recursive_triggers` was "initially turned OFF by default, for compatibility"
(sqlite.org, PRAGMA). With it off, rows deleted by REPLACE conflict
resolution produce no delete event (host probe P04). Turning it on for a
connection can change how the application's own triggers behave if they
modify their own table (risk R-06).

## Options considered

1. **Support exactly one connection** and document everything else as
   unsupported.
   - Honest but too narrow: capture already works across connections.
2. **Capture is multi-connection; guarantees that depend on per-connection
   settings or signals are scoped to connections the adapter controls.**
3. Option 2, **plus** the adapter turns `recursive_triggers` on for every
   connection it controls, by default, with an opt-out.

## Decision

Option 3, with `recursive_triggers` on by default and an opt-out (owner decision D-04, 2026-12-23):

- Capture of INSERT, UPDATE and DELETE is guaranteed for every connection.
- Capture of REPLACE-conflict deletions is guaranteed only for connections
  where `recursive_triggers` is on. The sqflite adapter turns it on by default
  on the connection it controls; `doctor` warns when it is off (DX-007);
  documentation explains the gap for other connections.
- Change signals are in-process only for writes through the adapter.

## Consequences

- Apps whose own triggers rely on recursive triggers being off can opt out
  and accept the REPLACE gap, which diagnostics then report.

## Risks

R-05 (adapter cannot configure every connection), R-06 (app trigger
behaviour changes).

## Validation

Q-02 (sqflite connection model) in M1; conformance tests with
`recursive_triggers` on and off.
