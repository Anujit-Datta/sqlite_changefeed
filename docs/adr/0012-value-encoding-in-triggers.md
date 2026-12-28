# ADR-0012: Value encoding inside triggers

- **Status:** Accepted (2026-12-28, decision D-17)
- **Date:** 2026-12-17, updated 2026-12-24 with M1 experiment E5, accepted 2026-12-28
- **Deciders:** repository owner
- **Requirements:** FR-006, FR-007, FR-011, FR-012, COMP-010

## Context

Capture triggers must record keys and row images using SQL only. The
recorded values must decode to exactly what the application stored: the
same storage class and the same value, including REAL values bit for bit
and BLOBs byte for byte.

M0 could only state the problem. M1 measured it on every target through
the real adapter ([E5 results](../testing/encoding-results.md),
raw data in
[`experiments/m1-device-probe/results/e5/`](../../experiments/m1-device-probe/results/e5/)):

- **JSON functions are missing on Android API 24 to 33** (SQLite 3.9.2 to
  3.32.2). A trigger that calls a missing function is created without error
  and then makes the application's own writes fail (E1, probes F02 to F04,
  F16, F17).
- **JSON prints REAL values with 15 significant digits** on SQLite 3.39 to
  3.51 (Android API 34 to 36, iOS 18.5 and 26.5): 122 of 2,000 random
  doubles survive (V02). Only the host's SQLite 3.55.0 printed them exactly.
- **`quote()` text** is exact for INTEGER, TEXT, BLOB and NULL everywhere,
  and for REAL on the x86_64 Android emulators (all 2,000 random doubles
  except one on API 34) and the Linux host. On the iOS simulators (Apple
  silicon) it is not: 1,575 of 2,000 random doubles on iOS 18.5 and 26.5
  (V02), and 1,612 of 2,037 values through the real trigger pipeline (V04).
- `quote()` and every other text form also lose the sign of `-0.0`, and
  `quote()` truncates TEXT at an embedded NUL character (V01, V04).
- **Native values copied by the trigger** into a typeless table survive
  exactly on every environment: 2,037 of 2,037 in V04, including `-0.0`,
  int64 limits, subnormals, infinities and 64 KiB TEXT and BLOB values.

## Options considered

1. **JSON** (`json_object` or `json_array`, BLOBs as `hex()`).
   Rejected on evidence: unavailable on Android API 24 to 33, lossy for REAL
   on SQLite before 3.52, and it needs a type tag to keep BLOB and TEXT
   apart.
2. **`quote()` literals concatenated into one TEXT record**, decoded by the
   Dart core. Works on every SQLite version, but REAL values are not exact
   on iOS, so it fails the exactness requirement on a P0 platform.
3. **Typed side table**: one row per captured column value. Exact, but it
   writes one row per column: 231 to 233 pages for 5,000 six-column rows
   against 138 to 140 for option 5, and up to twice the write time of the
   other candidates on the Linux host and iOS (V03).
4. **Runtime choice** between 1 and 2. Rejected: neither is exact on every
   target, and it doubles the test surface.
5. **Native shadow image (new in M1).** For each monitored table the
   product creates a typeless image table, `_cf_img_<table>(seq INTEGER
   PRIMARY KEY, <one column per captured column, no declared type>)`. The
   capture trigger inserts the change-log row and then the image row with
   `seq = last_insert_rowid()`. Because the image columns have no type
   affinity, SQLite stores each value exactly as the application stored it.

| Measured (V03, 5,000 inserts of a six-column row) | quote() text | json_object | json_array | shadow image | typed side table |
|---|---|---|---|---|---|
| Exact on every environment | No (iOS) | No | No | **Yes** | Yes |
| Available on Android API 24 to 33 | Yes | No | No | **Yes** | Yes |
| Database pages after the run (Linux, 4 KiB pages; baseline 57) | 159 | 210 | 160 | **138** | 231 |
| Median write time, Linux host (baseline 22 ms) | 55 ms | 52 ms | 51 ms | 51 ms | 110 ms |

Write times on emulators and simulators vary more between runs than
between candidates; see the raw files, and experiment E6 for the
benchmark.

## Decision

Accepted by the owner on 2026-12-28 ("Accept all", decision D-17),
including both consequences listed at the end of this section.


**Option 5, native shadow images, for every row image** (`after` and
`full` payloads, FR-006 and FR-007). Keys stay in `_cf_changes.pk` as
`quote()` text, which is exact for INTEGER and TEXT keys on every
environment and serves indexing and display; the image row carries the
exact key values as well.

Two consequences needed the owner's agreement, so they were part of D-17:

- **REAL key columns.** A key column with REAL values would be exact in the
  image but not in `pk` on iOS. Recommendation: reject REAL key columns at
  install time with a clear error, unless the table uses the rowid opt-in
  (as decided for tables without a primary key in D-06).
- **Embedded NUL characters in TEXT.** `sqflite` on iOS already truncates
  such values when the application reads them (V01), so the product cannot
  promise more than the adapter delivers. Recommendation: document it as an
  adapter limitation.

## Consequences

- One extra row per captured event for `after` and `full`; `keys` adds
  nothing. E6 measured `after_shadow` within the run-to-run spread of the
  text encodings on Android API 34 and the Linux host.
- The image table is product-owned (`_cf_` prefix, FR-015) and follows the
  table's columns, so it is created, verified and regenerated together with
  the triggers (ADR-0007, FR-021, FR-023). Compaction deletes image rows
  with their change-log rows.
- The raw `_cf_changes` layout remains internal before 1.0; consumers see
  decoded events and the stable JSON wire form
  ([change event model](../specs/change-event-model.md)).
- The [trigger design](../specs/sqlite-trigger-design.md) templates now
  use this encoding.

## Risks

R-09 (BLOB and large values) and R-19 (encoding correctness) are mitigated
by storing native values. Residual: physical ARM Android devices were not
measured (Q-04); the shadow image does not depend on SQLite's text
conversion, so this matters only for `pk`.

## Validation

M1 experiment E5, probes V01 to V04, on Android API 24 to 36, iOS 18.5 and
26.5 and the Linux host. Decided by the owner on 2026-12-28 (D-17).
