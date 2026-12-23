# ADR-0011: No Rust in the core

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** NFR-007, NFR-013

## Context

The charter asks whether Rust has a justified role. Per-row capture work runs
inside SQLite as SQL (ADR-0002), so Dart or Rust code does not sit on the hot
write path. A native component would add build tooling for every platform.

## Options considered

1. Rust for event encoding or a custom SQLite extension.
2. **Pure Dart and SQL; revisit only if benchmarks identify a hot spot that
   native code would fix.**

## Decision

Option 2. No Rust or other native code in the core or the P0 adapters. Any
future native component must be optional and isolated, and justified by
published benchmark results.

## Consequences

- Simple builds on every Flutter platform; pure-Dart core usable in the CLI.

## Risks

None material for P0 (risk R-18 tracks the possibility of a later need).

## Validation

Benchmarks in M1 and M2 (NFR-005).
