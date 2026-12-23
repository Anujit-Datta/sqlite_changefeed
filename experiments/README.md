# Experiments

This directory holds **non-production** experiments that gather evidence for
specification and architecture decisions. Nothing here is part of a published
package, and nothing here should be copied into package code without review.

| Experiment | Milestone | Purpose |
|---|---|---|
| [`m0-trigger-probe/`](m0-trigger-probe/) | M0 | Check SQLite trigger behaviour that the change-capture design depends on, against the host SQLite build. |

Each experiment records the exact environment it ran in and states which
conclusions it does **not** support.
