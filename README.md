# SQLite change feed

Reliable, trigger-based change capture for SQLite databases in Flutter and Dart
apps.

> **Status: specification phase (milestone M0).** Nothing is published yet.
> The requirements baseline and ADRs 0001 to 0011 are approved; nothing is
> implemented yet.

## What it is

SQLite change feed records every committed insert, update and delete on the
tables you choose into a durable, ordered change log inside the same database,
using SQLite triggers. Your app keeps writing through its existing database
code. A consumer, such as your own sync code, an audit view or a cache
invalidator, reads the log, processes events, acknowledges them, and the log is
compacted.

It is a **capture layer, not a sync engine**: it does not talk to a server,
resolve conflicts or choose a backend. See the
[vision and positioning](docs/product/vision.md) for how it compares with
SQLite Sync, PowerSync, ElectricSQL and Drift.

## Planned packages

| Package | Purpose | Priority |
|---|---|---|
| `sqlite_changefeed` | Core: event model, trigger generation, log reading, acknowledgement, compaction | P0 |
| `sqlite_changefeed_sqflite` | Adapter for `sqflite` | P0 |
| `sqlite_changefeed_cli` | Inspect a project, plan and apply setup, diagnose | P0 |

Adapters for `package:sqlite3` and Drift are planned later. Names are proposed
in [ADR-0001](docs/adr/0001-package-naming-and-monorepo-layout.md).

## Documentation

Start at the [documentation index](docs/README.md). Key documents:

- [Functional requirements](docs/requirements/functional-requirements.md)
- [System architecture](docs/specs/system-architecture.md)
- [Architecture decisions](docs/adr/README.md)
- [Open decisions](docs/project/decision-log.md)
- [Roadmap](docs/project/roadmap.md)

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md) and the
[code of conduct](CODE_OF_CONDUCT.md).

## License

Licensed under the [Apache License 2.0](LICENSE).
