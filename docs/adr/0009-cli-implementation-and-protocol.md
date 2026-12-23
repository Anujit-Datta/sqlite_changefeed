# ADR-0009: CLI implementation and machine-readable protocol

- **Status:** Accepted (2026-12-23, repository owner, decision D-13)
- **Date:** 2026-12-17
- **Deciders:** repository owner
- **Requirements:** FR-030 to FR-037, NFR-008, SEC-007, SEC-008

## Context

The CLI serves people at a terminal and coding agents or CI. The charter
prefers a standalone Dart executable over extending the Flutter CLI, and
requires JSON output, deterministic exit codes, no prompts in `--json` mode,
and explicit questions.

## Options considered

1. Extend `flutter` with a custom subcommand: not supported as a stable
   extension point. Rejected.
2. **Standalone Dart executable** in its own package, run with `dart run` or
   `dart pub global activate`.
3. Native binary in another language: adds a toolchain for no benefit.

For parsing Dart sources: regular expressions (fragile) or
`package:analyzer` syntax trees (robust, larger dependency).

## Decision

- Option 2, package `sqlite_changefeed_cli`, executable `changefeed`.
- `package:args` for argument parsing and `package:analyzer` for parsing
  sources (both maintained by the Dart team), added only to the CLI package.
- Every command has a versioned JSON envelope
  (`"schema": "sqlite_changefeed.cli/1"`), stable exit codes
  ([error model](../specs/error-model.md)), and a question protocol with IDs,
  allowed values and a `safety_critical` flag
  ([CLI spec](../specs/cli-and-codebase-inspection.md)).
- Apply is plan-based: it applies only a previously computed plan whose file
  checksums still match.

## Consequences

- Agents can drive the full flow without a terminal.
- `package:analyzer` versions track the Dart SDK closely; the CLI's SDK
  constraint must be maintained with care.

## Risks

R-08 (unsafe automatic edits), R-12 (incorrect detection).

## Validation

Fixture projects listed in the charter (Section 8); JSON Schema validation
tests; read-only checksum tests.
