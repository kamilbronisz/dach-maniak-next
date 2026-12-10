---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect]
source: Q-007 (PO: recommended, 2026-10-27), docs/research/2026-10-27-metagpt.md
supersedes: []
---
# 0009. Spec and plan are created per change

## Context
The playbook (ADR-0003) creates `spec.md` and `plan.md` per change. MetaGPT keeps a living PRD and system design for the whole product.

## Decision
- Spec and plan live only in `specs/<slug>/`, one directory per change.
- There is no living document of the whole system.

## Rejected alternatives
- B) Only living system documents. It departs from the playbook and mixes changes in one file.
- C) Per change plus a living `docs/system.md`. An extra document to maintain before the problem it solves appears.

## Consequences
- The `/spec` and `/plan` skills write only to `specs/<slug>/`.
- When agents start to lose the big picture (e.g. repeated conflicts between changes in `run.md`), the architect returns with a question about option C. That needs a new ADR.
