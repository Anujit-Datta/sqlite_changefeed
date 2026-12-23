# ADR-0001: Package naming and monorepo layout

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** NFR-012, NFR-013

## Context

The charter's provisional name `sqlite_sync` is already published on pub.dev by
SQLite AI. The owner chose **SQLite change feed** with the package name
`sqlite_changefeed`. The charter warns against premature package
proliferation. Dart has supported pub workspaces since 3.6.0: a root
`pubspec.yaml` lists members, each member sets `resolution: workspace`, and the
repository gets one shared lock file (dart.dev, "Pub workspaces").

On 2026-12-17 none of the names below were published on pub.dev. This is not
a trademark search (risk R-17).

## Options considered

1. **One package** containing core, sqflite adapter and CLI.
   - Simple to publish. Forces every user to depend on sqflite and on the
     CLI's dependencies (for example `package:analyzer`), and blocks pure-Dart
     use of the core.
2. **Three P0 packages in one repository (pub workspace)**: core, sqflite
   adapter, CLI; later adapters as further packages.
   - Clean dependency boundaries; users pull only what they use. Slightly more
     release work.
3. **Separate repositories per package.**
   - Strong isolation, but cross-package changes need coordinated PRs; too
     heavy for a small team.

## Decision

Option 2. One public repository, one pub workspace:

```text
sqlite_changefeed/                 (repository root, workspace pubspec)
  packages/
    sqlite_changefeed/             core, pure Dart
    sqlite_changefeed_sqflite/     sqflite adapter (Flutter)
    sqlite_changefeed_cli/         CLI (pure Dart executable)
  examples/
    sqflite_pos_demo/              example Flutter app
  docs/
  experiments/
```

Later packages, by the same stem: `sqlite_changefeed_sqlite3`,
`sqlite_changefeed_drift`, and an optional new-app package whose name is
decided when it is designed (`sqlite_changefeed_builder` is a placeholder).
The CLI executable name `changefeed` is a proposal.

## Consequences

- The core cannot import Flutter or any wrapper.
- Workspace members need Dart `^3.6.0` or higher in their SDK constraint,
  compatible with the proposed floor of `>=3.10.0` (NFR-012).
- A single shared resolution "increases the risks of dependency conflicts"
  (dart.dev); acceptable because the dependency set is small.

## Risks

- Name collision or trademark issue found later (R-17).
- Workspace tooling for publishing several packages needs a release script
  (to be specified in M7).

## Validation

Accepted by the owner on 2026-12-23 (decision D-02). Re-check pub.dev availability right
before the first publish.
