# ADR-0007: Trigger installation, upgrade, removal and verification

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-015, FR-020 to FR-023, NFR-004

## Context

Installing triggers is a schema change on the user's database. It must be
idempotent, recoverable and verifiable, and must never touch objects the
product does not own.

## Options considered

1. `CREATE TRIGGER IF NOT EXISTS` statements run individually.
   - Idempotent by name, but cannot detect an outdated definition, and a
     failure part-way leaves a partial set.
2. **Transactional reconcile with fingerprints.** Compute the expected set of
   product objects from configuration and the live schema; compare with what
   exists (by name and fingerprint); drop and recreate differing product
   triggers; all in one write transaction; record fingerprints in
   `_cf_tables`.

## Decision

Option 2. SQLite executes DDL inside transactions, so a failed reconcile
rolls back completely. Only objects with the `_cf_` prefix **and** recorded
in `_cf_tables` (or the fixed product tables) are ever dropped. An object with
the prefix that the product did not record is a `name_conflict` error.

Persistent triggers only; no TEMP triggers (host probe P09).

## Consequences

- Re-running install is safe (FR-020); verification is a read-only diff of
  the same comparison (FR-021).
- Upgrades of the product's own schema reuse the same reconcile step.

## Risks

R-04 (collisions), R-07 (schema drift).

## Validation

Integration tests with injected failures between statements; install twice;
manual edit of a trigger detected as `outdated`.
