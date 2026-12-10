---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-006 (PO: recommended, 2026-10-27), docs/research/2026-10-27-metagpt.md
supersedes: []
---
# 0008. Cost limit per task

## Context
Unattended loops (Stop hook, retry, pstack autonomous run) can run for a long time without a human. MetaGPT stops the team when the budget runs out (`Team.invest`). We want to stop a looping task, not the whole factory.

## Decision
- `factory/project-owner.yaml` has a field `task_cost_limit_usd`. Starting value: 20 USD. The PO changes it in the file without a new ADR.
- The cost of a task (feature or bug) is counted from opening `specs/<slug>/run.md` to marking the PR ready (change: Q-023, ADR-0017) and goes to the `cost_usd` field in `run.md`.
- When the limit is exceeded, `product-owner` stops that task, saves the state to disk and asks the PO through `/po-question` (continue with a new limit / abort). Other tasks go on.

## Rejected alternatives
- A) No limit, only a cost report. A looping task burns the budget until the end of the day.
- C) A daily limit per project. One looping task stops the whole factory.

## Consequences
- At the start, the limit is enforced by a rule in `product-owner.md` (text, not a mechanism). If a task exceeds the limit despite the rule, the next step is a hook that reads the session cost (principle: fix the harness, not the model).
- Unlocks unattended work (pstack autonomous run).
