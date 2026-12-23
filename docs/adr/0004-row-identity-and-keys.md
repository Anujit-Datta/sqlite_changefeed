# ADR-0004: Row identity, composite keys and tables without a primary key

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-007, FR-008, FR-009, FR-013

## Context

Consumers need a stable identity for each row. SQLite tables may have an
`INTEGER PRIMARY KEY` (rowid alias), another single or composite primary key,
no declared key (implicit rowid only), or be `WITHOUT ROWID`. "The VACUUM
command may change the ROWIDs of entries in any tables that do not have an
explicit INTEGER PRIMARY KEY" (sqlite.org, VACUUM).

## Options considered

1. **Always use rowid.** Simple, but unstable after VACUUM for tables without
   `INTEGER PRIMARY KEY`, and meaningless to a server. Does not exist for
   `WITHOUT ROWID` tables.
2. **Declared primary key; reject tables without one.** Stable and meaningful.
   Some legacy tables cannot be monitored.
3. **Declared primary key; tables without one only by explicit opt-in to
   rowid identity, with the limitation documented.**

## Decision

Option 3. The key is the declared primary key in declared order, single or
composite, for rowid and `WITHOUT ROWID` tables alike. Tables without a
declared key are rejected unless listed in `rowid_tables`. For those, the key
is the rowid and the documentation states the VACUUM limitation.

A primary key changed by UPDATE produces one `update` event carrying the new
key and the previous key (`previousKey`), rather than a delete plus insert, so
that consumers see one logical change.

## Consequences

- `inspect` and `doctor` report tables without a primary key (FR-008).
- Key encoding must keep SQLite storage classes (integer `1` and text `'1'`
  are different keys).

## Risks

R-03 (key changes mishandled by consumers), R-16 (rowid instability for
opt-in tables).

## Validation

Integration tests with composite keys, `WITHOUT ROWID`, key-changing UPDATE,
and VACUUM on an opt-in rowid table. Owner decision D-06 (2026-12-23): reject by default, rowid by opt-in.
