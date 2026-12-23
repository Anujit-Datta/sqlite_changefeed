# ADR-0012: Value encoding inside triggers

- **Status:** Proposed, pending M1 evidence. The M1 experiment plan that will decide it was accepted on 2026-12-23 (decision D-11).
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-006, FR-007, FR-011, FR-012, COMP-010

## Context

Triggers must encode keys and row images into the change log using SQL only.
Facts:

- JSON functions are built in by default only "as of SQLite version 3.38.0"
  (sqlite.org). Android API 24 to 33 ship SQLite 3.9 to 3.32 (Android docs).
  Whether those builds include JSON1 is **unverified** (Q-01).
- `json_object()` raises an error for a BLOB that is not JSONB (sqlite.org;
  host probe P10: "JSON cannot hold BLOB values"). An error inside the trigger
  would abort the application's write.
- Storage classes must survive (integer `1` is not text `'1'`).

## Options considered

1. **JSON via `json_object` / `json_array`**, with BLOBs wrapped in `hex()`.
   - Readable raw rows; easy server-side debugging. Depends on JSON support on
     every target. BLOB and text become indistinguishable after `hex()` unless
     the column type is recorded separately.
2. **Portable SQL-literal encoding via `quote()`**, concatenated into a
   delimited record and decoded by the Dart core.
   - Works on every SQLite version; `quote()` renders BLOBs as `X'..'`, keeps
     text and numbers distinct. Raw rows are less readable. Exact round-trip
     of REAL values through `quote()` must be verified.
3. **Typed side table**: one row per captured column value with a type column.
   - Exact and simple to decode, but multiplies inserts per write.
4. **Runtime choice**: JSON where available, otherwise option 2, with
   `format_version` telling them apart.
   - Most flexible; doubles the test surface.

## Decision (proposed)

Defer the final choice to M1 and decide on evidence. Working recommendation:
**option 2 as the single internal encoding**, because it works on every target
SQLite without feature detection and handles BLOBs exactly; consumers never
see it, because the Dart API decodes events and offers a stable JSON wire form
([change event model](../specs/change-event-model.md#4-wire-format-for-consumers)).

M1 must measure options 1 and 2 for: availability on Android API 24 to 33
emulator images and iOS simulators, REAL round-trip exactness, write overhead,
and bytes per event.

## Consequences

- The raw `_cf_changes` layout is not a public contract before 1.0.
- If option 1 wins, the SQLite feature floor rises or detection is required.

## Risks

R-09 (BLOB and large values), R-19 (encoding correctness).

## Validation

M1 probe and benchmark results; owner decision D-11 (2026-12-23) approved the
M1 experiment plan, not the encoding itself.
