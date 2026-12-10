---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-004
supersedes: []
---
# 0004. No answer from the PO: default only for reversible decisions

## Decision
- Every question has a field `Reversible: yes|no`.
- If there is no answer after `sla_hours` from `factory/project-owner.yaml`, the agent accepts the recommendation only for `Reversible: yes`. It then writes `Answer: <option> (accepted by default, <date>)` and writes an ADR. The PO can reverse it with a new ADR.
- A question with `Reversible: no` (data, deploy, customer communication) always waits for the PO.
- While waiting, the agent takes other tasks.

## Rejected alternatives
- A) Always wait. The human then returns to the critical path (playbook p. 27).
- B) Default for all decisions. It risks irreversible effects.

## Consequences
`product-owner` checks the SLA on every run.
