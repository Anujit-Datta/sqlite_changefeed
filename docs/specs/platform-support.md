# Platform support

| | |
|---|---|
| **Status** | Approved (2026-12-23, decision D-13) |
| **Date** | 2026-12-17 |
| **Requirements** | COMP-001 to COMP-011, NFR-012 |

The authoritative list with evidence status is the
[compatibility matrix](../requirements/compatibility-matrix.md). This page
explains the reasoning per platform.

| Platform | Initial target | SQLite source with sqflite | Notes |
|---|---|---|---|
| Android | P0 | Device SQLite; 3.9 on API 24 up to 3.50 on API 36.1 and 37 (Android docs) | Widest version spread; drives the SQL feature floor (COMP-010). OEM builds may differ. |
| iOS | P0 | Device SQLite (version per iOS release not yet confirmed) | Measure on simulators in M1 (Q-03). |
| macOS | P1 | sqflite supports macOS | Same code path as iOS expected; must be tested. |
| Linux, Windows | P0 for tests, P1 for apps | `sqflite_common_ffi` loads a SQLite library | Main CI platform for the conformance suite. |
| Web | Deferred | — | Different storage and threading model; needs its own design. |

## Supported SDKs (proposed)

- Core and CLI: Dart `>=3.10.0` (NFR-012).
- sqflite adapter: at least sqflite's own floor (sqflite 2.4.7 declares Dart
  `^3.12.0` and Flutter `>=3.44.0`).
- CI tests the declared minimum and the current stable (Flutter 3.50.3 /
  Dart 3.14 on 2026-12-17).

## Architectures

Capture runs in SQL inside SQLite, so it has no architecture-specific code.
Adapters inherit the architecture support of their wrapper.
