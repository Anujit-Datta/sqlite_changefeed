# ADR-0006: Adapters own connections and transaction boundaries

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-004, FR-020, FR-024, FR-026, FR-027

## Context

Wrappers differ in how connections and transactions work. sqflite requires
using the transaction object inside `transaction()` ("DON'T use the database
object in a transaction ... will deadlock!") and does not support concurrent
read and write transactions. `package:sqlite3` is synchronous and recommends a
background isolate. Drift has its own executors.

## Options considered

1. **Core opens its own connection** to the database file.
   - Independent of the app, but creates a second writer, path discovery
     problems, and different per-connection settings.
2. **Adapter wraps the app's existing database object** and exposes a minimal
   executor and transaction interface to the core.

## Decision

Option 2. The core never opens a database file. Every core operation runs
through the adapter, on the app's connection, using the wrapper's own
transaction mechanism. The adapter contract is specified in
[`adapter-contract.md`](../specs/adapter-contract.md).

## Consequences

- No extra connection and no path guessing.
- Install, migration and remote-apply run inside the app's transaction model.
- Each adapter must pass the conformance suite to be called supported.

## Risks

R-05 (per-connection settings the adapter cannot reach).

## Validation

Conformance suite (FR-027).
