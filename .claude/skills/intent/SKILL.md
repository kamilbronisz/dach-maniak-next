---
name: intent
description: Use when the Project Owner brings a new idea, request or problem and there is no `intent/<slug>.md` for it yet. Interviews the PO about intent only and writes `intent/<slug>.md`, the first artifact of the chain (ADR-0003).
---

Turn a PO request into `intent/<slug>.md`. The PO accepts it before `/spec` runs.

## Steps

1. Pick a short kebab-case `<slug>` for the change. If `intent/<slug>.md` exists, update it instead of starting over.
2. Probe the facts yourself before asking anything: read the code, `docs/`, existing `intent/` and `specs/`, `docs/adr/`. Never ask the PO what the repo can answer.
3. Ask the PO only about intent: what problem, for whom, what outcome they want, what must not change. One question at a time, multiple choice with a recommendation where possible.
4. A product call you cannot settle in the interview (see `product_calls` in `factory/project-owner.yaml`) goes to `/po-question`. List its `Q-NNN` under Open questions and keep going.
5. Write the file with the template below, commit it, then ask the PO to accept it and give the exact command: `./scripts/accept intent/<slug>.md`, run by the PO in their own terminal. Never write `accepted` yourself and never run that command; the `accept-guard` hook refuses both. The intent is accepted when `./scripts/accept-check intent/<slug>.md` exits 0. Commit the line the PO's command changed.

## Template

```markdown
# <Title>

Status: proposed

## Problem
<what is wrong or missing today, in the PO's words>

## Proposed outcome
<what is true when this is done, observable by the PO>

## Affected users and systems
- <user group / system>: <how it is affected>

## Constraints
- <deadline, compatibility, things that must not change>

## Open questions
- Q-NNN: <one line> (or "none")
```

## Rules

- Intent only. No solution design, no stack choices, no tasks. Those belong to `/spec` and the plan.
- Write down what the PO said, not what you guessed. Anything unconfirmed is an open question.
