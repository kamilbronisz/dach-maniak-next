---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-003
supersedes: []
---
# 0003. SDLC artifact chain from the Anthropic playbook

## Decision
The artifact chain:
1. `intent/<slug>.md` — the PO accepts.
2. `specs/<slug>/spec.md` — the PO accepts.
3. `specs/<slug>/plan.md` — written in plan mode.
4. PR + `REVIEW.md`.

Rules:
- Each stage ends with a commit of its artifact, and the next stage starts by reading it.
- A different agent writes the code than the one that verifies it (`verifier`).

## Rejected alternatives
- B) No `intent.md`. The PO loses the first acceptance point.
- C) Spec Kit / BMAD. Their artifacts compete with the playbook's artifacts.

## Consequences
- The `product-owner` pipeline stages from stage 3 up are already defined.
- We need the skills `/intent` and `/spec` and the `verifier` agent.
