# Contributing to SQLite change feed

Thank you for your interest. The project is at milestone **M0**
(specification); there is no package code yet. Contributions to the
specification are welcome now.

## How the project works

The project is **specification first**. Behaviour is agreed in documents
before it is implemented:

1. Requirements in [`docs/requirements/`](docs/requirements/) (stable IDs such
   as `FR-001`).
2. Technical specifications in [`docs/specs/`](docs/specs/).
3. Architecture decision records in [`docs/adr/`](docs/adr/).
4. Code and tests that trace back to those IDs, recorded in the
   [traceability matrix](docs/project/traceability-matrix.md).

A requirement or ADR stays `proposed` until the maintainer approves it, and
the approval is recorded in the [decision log](docs/project/decision-log.md).
The M0 baseline was approved on 2026-12-23.

## Ways to help now

- Review open specification pull requests and the decisions in the
  [decision log](docs/project/decision-log.md).
- Report a factual error about SQLite, a wrapper or a platform, with a link to
  the source or a reproducible probe.
- Run the M0 probe on another SQLite build and share the output:
  `python3 -I experiments/m0-trigger-probe/probe.py`.

## Pull requests

- Keep each pull request to one concern and reference the requirement or ADR
  IDs it touches.
- Use Conventional Commits for titles, for example `docs(spec): ...`,
  `feat(core): ...`, `fix(sqflite): ...`.
- Describe what you verified and how, with exact commands.
- Once code exists, every pull request must pass:

  ```bash
  dart format --output=none --set-exit-if-changed .
  dart analyze --fatal-infos
  dart test
  ```

- Do not include real user data, credentials or private database files in
  tests, fixtures or issues.

## Code of conduct

This project follows the [Contributor Covenant 2.1](CODE_OF_CONDUCT.md)
(decision D-12). The reporting contact is given in that file.

## Security issues

Do not open a public issue for a vulnerability. See [SECURITY.md](SECURITY.md).
