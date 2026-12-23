# Personas and use cases

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |

Personas are illustrative composites, not research findings. They exist to
test whether requirements serve a real need. Each use case lists the
requirements it drives.

## 1. Personas

### P-1: Maintainer of an existing sqflite app

- Runs a point-of-sale or inventory app in production. Data lives in one
  SQLite file opened through `sqflite`, with a `DatabaseHelper` class, raw SQL
  in a few places, and `onUpgrade` migrations.
- Needs to push local sales and stock changes to a company backend when a
  connection is available.
- Cannot afford a rewrite, cannot lose a sale, and must explain to a manager
  what is and is not synchronised.
- **Success:** adds the package, runs one command, and trusts that every write
  to the chosen tables appears in the feed.

### P-2: Team starting a new offline-first app

- Wants a clean local data layer and a reliable outbox from day one.
- Might later use Drift, or the optional Dart-first API (deferred).
- **Success:** capture is part of the database setup rather than a
  convention every developer must remember.

### P-3: Backend or sync engineer

- Owns the server side. Wants a stable, versioned event format with clear
  semantics: ordering, identity, and what an UPDATE event contains.
- **Success:** can write a consumer once and rely on the event schema.

### P-4: Coding agent or CI pipeline

- Runs non-interactively. Needs deterministic JSON output, stable exit codes
  and explicit questions with allowed values.
- **Success:** can inspect, plan, apply with recorded consent, and verify,
  without guessing.

## 2. Use cases

| ID | Use case | Persona | Main requirements |
|---|---|---|---|
| UC-01 | Capture every committed change to chosen tables of an existing sqflite database | P-1 | FR-001 to FR-005, FR-007 |
| UC-02 | Read changes in order, upload them, acknowledge them, and compact the log | P-1, P-3 | FR-016, FR-017, FR-018 |
| UC-03 | Apply changes received from a server without re-capturing them as local changes | P-1, P-3 | FR-024 |
| UC-04 | Inspect a project and get an integration plan without any file being changed | P-1, P-4 | FR-030, FR-031, FR-032 |
| UC-05 | Apply the plan after reviewing a dry run | P-1, P-4 | FR-033, FR-034 |
| UC-06 | Verify that triggers are installed and current, before release or in CI | P-1, P-4 | FR-021, FR-035 |
| UC-07 | Keep capture correct across a schema migration | P-1, P-2 | FR-023 |
| UC-08 | Exclude sensitive columns from event payloads | P-1, P-3 | FR-011, SEC-004 |
| UC-09 | Remove capture completely and leave the app's own schema untouched | P-1 | FR-022 |
| UC-10 | Get a UI refresh signal when the feed grows | P-1, P-2 | FR-019 |
| UC-11 | Define schema and queries in Dart for a new app (deferred) | P-2 | FR-040 |

## 3. Example: UC-01 to UC-03 end to end

1. At app start, the app opens its database with sqflite as today, then calls
   the adapter once to make sure capture is installed and current.
2. The app keeps writing with its existing code.
3. A background job reads events after the last acknowledged sequence number,
   sends them to the backend, and acknowledges the highest sequence the backend
   confirmed.
4. When the backend sends changes back, the app applies them inside a
   "remote apply" scope so they are not captured again.

The exact Dart API for these steps is specified in
[`dart-api-design.md`](../specs/dart-api-design.md) and is a proposal.
