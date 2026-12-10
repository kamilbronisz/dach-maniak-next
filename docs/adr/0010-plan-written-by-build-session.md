---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-008 (PO: recommended, 2026-10-27), docs/research/2026-10-27-metagpt.md, playbook s. 19–21
supersedes: []
---
# 0010. The Build session writes `plan.md` in plan mode

## Context
The MetaGPT research proposed a `planner` agent. The playbook writes `plan.md` in plan mode, in the same session that then implements it. The `verifier` already separates maker from checker, so a new agent adds no check.

## Decision
- The Build session writes `specs/<slug>/plan.md` in plan mode (`/plan`), then implements it in `/pstack:poteto-mode` (ADR-0005).
- There is no `planner` agent. `architect` still designs the process, not the product.
- `verifier` checks that the code matches the plan: every file in the diff is in the `plan.md` tasks, or the deviation is recorded in `plan.md`. It also checks every AC.

## Rejected alternatives
- A) A new `planner` agent. It adds an agent and a context handoff without a new check.
- B) `architect` extended to product architecture. It mixes process design with product design.

## Consequences
- The Build stage in `product-owner.md` and `CLAUDE.md` describes plan and implementation as one session.
- `verifier.md` has a `PLAN` row in the requirements table.
