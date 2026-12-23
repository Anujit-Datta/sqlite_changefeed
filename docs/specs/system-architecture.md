# System architecture

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Related** | [ADR-0001](../adr/0001-package-naming-and-monorepo-layout.md), [ADR-0002](../adr/0002-trigger-based-capture.md), [ADR-0006](../adr/0006-adapter-owns-connections-and-transactions.md) |

## 1. Overview

```mermaid
flowchart LR
  subgraph App["Flutter app (unchanged write code)"]
    Repo["Repositories, raw SQL, batches"]
  end
  subgraph Adapter["sqlite_changefeed_sqflite"]
    AdapterAPI["Adapter: connection, transactions, pragmas, feature detection"]
  end
  subgraph Core["sqlite_changefeed (pure Dart)"]
    Gen["Trigger and schema generator"]
    Life["Install / verify / uninstall"]
    Read["Read / acknowledge / compact"]
    Model["Event model and decoding"]
  end
  subgraph DB["SQLite database file"]
    Tables["App tables"]
    Triggers["_cf_ triggers"]
    Log["_cf_changes and metadata"]
  end
  CLI["sqlite_changefeed_cli"] -->|inspect, plan, apply, doctor| App
  CLI -->|verify fixture or device copy| DB
  Repo -->|INSERT / UPDATE / DELETE| Tables
  Tables --> Triggers --> Log
  AdapterAPI --> Core
  Core -->|SQL through adapter| DB
  Consumer["Consumer: upload worker, UI"] --> Read
```

Capture itself involves **no Dart code**: the app writes to its tables, the
`_cf_` triggers run inside SQLite in the same transaction, and the change log
grows. Dart code runs only to install capture, read and acknowledge events,
and diagnose.

## 2. Components

| Component | Package (proposed) | Responsibilities | Must not |
|---|---|---|---|
| Core | `sqlite_changefeed` | Event model; product schema; trigger SQL generation; install, verify, uninstall planning; read, acknowledge, compact; decoding; configuration model | Depend on Flutter or on any specific wrapper; open database files itself |
| sqflite adapter | `sqlite_changefeed_sqflite` | Implement the adapter contract on a sqflite `Database`; per-connection setup; feature detection; change signal | Change how the app writes data |
| CLI | `sqlite_changefeed_cli` | Inspect projects; produce plans and questions; apply with consent; doctor and status | Write anything without an apply step; use the network |
| Conformance suite | `sqlite_changefeed` (test library, proposed `package:sqlite_changefeed/testing.dart`) | Shared behavioural tests for adapters | Depend on a specific wrapper |
| Later adapters | `sqlite_changefeed_sqlite3`, `sqlite_changefeed_drift` | Same contract for other wrappers | — |
| Later new-app API | `sqlite_changefeed_builder` (name provisional) | Optional schema and query API | Live in the core package |

## 3. Data flow

1. **Install (once per schema version).** The adapter reads the live schema
   (`sqlite_master`, `PRAGMA table_info`, `PRAGMA index_list` or equivalent),
   the core generates product tables and triggers for the configured tables,
   and the adapter executes them in one transaction (FR-020).
2. **Capture (every write).** Each row change fires an AFTER trigger that
   inserts one row into `_cf_changes` (FR-001 to FR-004).
3. **Consume.** A consumer reads events after its cursor, processes them, and
   acknowledges up to a sequence (FR-016, FR-017).
4. **Compact.** Acknowledged events are deleted (FR-017).
5. **Verify.** At start-up or in CI, the core compares installed triggers to
   expected fingerprints (FR-021).

## 4. Package dependency rules

```text
sqlite_changefeed_cli ──► sqlite_changefeed
sqlite_changefeed_sqflite ──► sqlite_changefeed, sqflite
sqlite_changefeed (core) ──► Dart SDK only (plus small Dart-team packages if justified)
```

The core never imports an adapter. Adapters never import each other.

## 5. Key design choices (summary)

| Topic | Proposal | Record |
|---|---|---|
| Capture mechanism | Persistent AFTER row triggers | ADR-0002 |
| Event payload | Per-table policy, default `after` | ADR-0003 |
| Keys | Declared primary key; no-PK tables rejected by default | ADR-0004 |
| Log schema and ordering | `AUTOINCREMENT` sequence; ack cursor; compaction | ADR-0005 |
| Connections and transactions | Adapter owns them; core never opens files | ADR-0006 |
| Trigger lifecycle | Transactional install with fingerprints | ADR-0007 |
| Connections supported | Any number of connections to one file; notifications in-process only | ADR-0008 |
| CLI | Standalone Dart executable, versioned JSON | ADR-0009 |
| New-app API | Separate package, deferred | ADR-0010 |
| Rust | No role in P0 | ADR-0011 |
| Value encoding | To be decided after M1 probes | ADR-0012 |
