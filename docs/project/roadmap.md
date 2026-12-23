# Roadmap and status

| | |
|---|---|
| **Status** | M0 baseline approved (2026-12-23); review PR awaiting merge |
| **Date** | 2026-12-17, updated 2026-12-23 |

Milestones follow the charter (Section 10). Each milestone ends with a pull
request reviewed and merged by the owner. Dates are not estimated; progress
is tracked by requirement status.

| Milestone | Delivers | Exit criteria | Status |
|---|---|---|---|
| **M0** Discovery and specification | Audit, vision, requirements, specs, ADRs, risk register, traceability, decision requests, host probe | Owner approves the baseline and M1 scope (D-13) | Approved 2026-12-23; PR awaiting merge |
| **M1** Core technical proof | Probes on Android emulators and iOS simulators; encoding comparison; suppression and REPLACE tests; first benchmarks | Reproducible results; ADR-0012 decided; event model and trigger strategy confirmed | Not started |
| **M2** Core engine | Product schema, trigger generator, install/verify/uninstall, read/ack/compact, conformance suite | P0 core requirements pass on `sqflite_common_ffi`; limits documented | Not started |
| **M3** First adapter | `sqlite_changefeed_sqflite`, example app | Conformance suite passes on declared Android and iOS versions | Not started |
| **M4** CLI | `inspect`, `init`, `doctor`, `status` with JSON | Fixture projects pass; no silent unsafe change | Not started |
| **M5** Second adapter and developer experience | `package:sqlite3` and/or Drift adapter, docs | Matrix and examples accurate | Not started |
| **M6** Optional new-app API | Separate package, if approved | Typed API, migrations, tests, Drift comparison | Not started |
| **M7** Release readiness | Security review, benchmarks, compatibility results, changelog, release checklist | Owner authorises publication | Not started |

## Requirement status ledger

All 74 requirements (37 FR, 16 NFR, 11 COMP, 10 SEC) were approved on 2026-12-23
(decision D-13). None is implemented or verified. See the [traceability matrix](traceability-matrix.md).
