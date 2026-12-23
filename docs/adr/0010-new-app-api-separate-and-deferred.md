# ADR-0010: New-app query builder as a separate, deferred package

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-040

## Context

The vision includes an optional Dart-first schema and query API for new apps.
Drift already offers a mature typed query layer with code generation and
reactive streams. Building a competing ORM is expensive and outside the core
value (risk R-13).

## Options considered

1. Build the API into the core package now.
2. **Separate optional package, designed only after the core and the first
   adapter are stable (M6).**
3. Never build it; recommend Drift plus the Drift adapter for new apps.

## Decision

Option 2, with option 3 as the documented recommendation until then: new apps
that want a typed API should use Drift, and the Drift adapter (P1) adds
capture. The new-app package, if built, is a thin query builder, not a full
ORM, and must state plainly how it differs from Drift.

## Consequences

- No new-app API in the first release.
- The core stays small and focused.

## Risks

R-13 (scope creep).

## Validation

Revisit at M6 with evidence of demand.
