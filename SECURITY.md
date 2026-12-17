# Security policy

## Status

SQLite change feed is in its specification phase (milestone M0). No package
has been published and no version is supported yet.

## Reporting a vulnerability

Please report security problems **privately** through GitHub's
[private vulnerability reporting](https://docs.github.com/en/code-security/security-advisories/guidance-on-reporting-and-writing-information-about-vulnerabilities/privately-reporting-a-security-vulnerability)
for this repository (**Security** tab, then **Report a vulnerability**). Do not
open a public issue.

Include the affected package and version, the platform, steps to reproduce and
the impact you expect. Do not include real personal data.

## Scope

The project's threat model is in
[docs/requirements/security-and-privacy.md](docs/requirements/security-and-privacy.md).
In short:

- The libraries and the CLI make no network calls and collect no telemetry.
- Change payloads are stored in the application's own database file and share
  its protection. Applications choose which columns are captured and when
  acknowledged changes are deleted.
- Generated SQL quotes and validates every identifier against the live schema.

## Supported versions

| Version | Supported |
|---|---|
| None released | Not applicable |

This table will be updated with the first release.
