---
name: spec
description: Use when `intent/<slug>.md` is accepted by the Project Owner and `specs/<slug>/spec.md` does not exist or needs revision. Turns the intent into a spec with numbered, checkable acceptance criteria (ADR-0003, MetaGPT PRD fields).
---

Turn `intent/<slug>.md` into `specs/<slug>/spec.md`. The PO accepts the spec before the plan is written.

## Steps

1. Run `./scripts/accept-check intent/<slug>.md`. Anything but exit 0: stop and say so; a spec needs an accepted intent. Then read `intent/<slug>.md` and probe the code and `docs/` for facts. Do not ask the PO what the repo can answer.
2. Fill the template below. Keep the same `<slug>`.
3. Fill `## Unknowns and assumptions`. Every uncertain product call is an unknown routed to the PO: write `[NEEDS CLARIFICATION: Q-NNN]` at the spot and raise it with `/po-question`. Never guess. While any referenced question is open, the `po-gate` hook blocks all code edits in the repo, not only this feature's; the spec itself stays editable.
4. Every default you filled in yourself is an assumption `An`, cited at the spot as `[ASSUMPTION An]`. A default the PO has not seen is a spec defect. An assumption a user could observe (behaviour, UX, copy, business rules, scope) goes to the PO as its own `/po-question`, with the assumption as the recommendation; mark the spot `[ASSUMPTION An] [NEEDS CLARIFICATION: Q-NNN]` until it is answered. One assumption per question; never bundle them, and never treat accepting the spec as accepting them.
5. Ask the PO to accept the spec once no `blocking` unknown is open. List the open assumption questions in the request and give the exact command: `./scripts/accept specs/<slug>/spec.md`, run by the PO in their own terminal. Never write `accepted` yourself. Every later edit of the spec, also marking an assumption `confirmed`, cancels the acceptance (`./scripts/accept-check` prints `void`) until the PO runs the command again, so make such edits in one go and say what changed.

## Template

```markdown
# <Title>

Intent: `intent/<slug>.md`
Status: proposed

## Original requirement
> <verbatim PO quote, unedited>

## Goals
1. <at most 3 goals>

## User stories
- As a <user>, I want <action>, so that <benefit>.

## Requirement pool
- P0: <must have, the change fails without it>
- P1: <should have>
- P2: <nice to have>

## Acceptance criteria
- AC-1: <observable behaviour>
  - Check: `<executable command or test that passes only when AC-1 holds>` (or "manual: <steps>" when no executable check is possible)

## Out of scope
- <what this change deliberately does not do>

## Unknowns and assumptions
| ID | Unknown | What depends on it | Route | Criticality |
|---|---|---|---|---|
| U1 | <what we don't know> | <AC-n, P0/P1 item> | PO (Q-NNN) \| research | blocking \| shaping \| cosmetic |

| ID | Assumption | Observable | Status |
|---|---|---|---|
| A1 | <the default we took> | yes (Q-NNN) \| no | open \| confirmed (Q-NNN) \| replaced (Q-NNN) |

(Write "none" under a table that has no rows.)
```

## Rules

- Each acceptance criterion is testable on its own. Prefer an executable check; manual is the exception and says why.
- Requirements say what, not how. No stack choices, no file layout. That is the plan's job.
- Every P0 requirement is covered by at least one AC.
- One spec per change, in `specs/<slug>/`. There is no living whole-system document (ADR-0009).
- Criticality: `blocking` = the spec cannot be accepted until answered; `shaping` = changes an AC, the spec may go on with a stated assumption; `cosmetic` = changes no AC.
- A `research` unknown is settled by an experiment or prototype, not by the PO. Write the result into its row.
- Unanswered assumption questions follow ADR-0004 like any other question: `Reversible: yes` takes the recommendation after `sla_hours`, and the PO is told each one by name.
