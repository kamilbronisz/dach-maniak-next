---
name: plan
description: Use when an accepted `specs/<slug>/spec.md` needs an implementation plan. Turns the spec into `specs/<slug>/plan.md`: approach, interfaces, call flow, dependency-ordered tasks with runnable done-checks, and an AC-to-check map. Also use to update `plan.md` when the implementation deviates from it.
---

# Plan

Turn `specs/<slug>/spec.md` into `specs/<slug>/plan.md`. Nothing is implemented without an accepted plan (ADR-0003).

## Steps

1. Run `./scripts/accept-check specs/<slug>/spec.md` (add `specs/<slug>/design.md` when it exists). Anything but exit 0: stop and say so; a plan needs an accepted spec. Then read `specs/<slug>/spec.md` in full. If it has an open `[NEEDS CLARIFICATION: Q-NNN]` that the plan depends on, plan around it or stop; never guess a product call.
2. Probe the codebase for facts (existing modules, names, conventions). Facts are looked up, never asked.
2a. Run `./scripts/lessons for <the area:<x> labels of the issue>` and read every line it prints. A lesson that applies goes under `## Shared knowledge` with its slug. A lesson you set aside gets one line there with the reason.
3. Technical unknowns are settled by a small experiment or prototype, not by asking. Product unknowns go to `/po-question` and into `## Open questions`.
4. Write `plan.md` from the template below. Keep it tech-agnostic where the spec is; name real files where the codebase exists.
5. Run the self-review checklist and fix every miss before handing the plan over.

## Template

````markdown
# Plan: <feature name>

Spec: `specs/<slug>/spec.md`

stop_list: none | <the night_stop kinds (factory/project-owner.yaml) that these tasks touch>

## Approach

<2–5 sentences: the chosen approach, and the main alternative rejected with why.>

## Interfaces & data structures

```mermaid
classDiagram
    class Example {
        +field: Type
        +operation(input) Output
    }
```

## Call flow

```mermaid
sequenceDiagram
    participant A
    participant B
    A->>B: request
    B-->>A: response
```

## Tasks

In dependency order. Each task is one verifiable unit.

### T1: <name>
- Files: `<path>`, `<path>`
- Interfaces: consumes <…> / produces <…>
- parallel: yes|no
- tier: light|standard|heavy
- done: `<command that exits 0 when the task is done, e.g. ./scripts/check>`
- needs: <HA-NNN, … — only when the task cannot succeed before a human action in `human-actions.md` is done; omit otherwise>

## Verification

Channel: `check` (`./scripts/check` or a named test) | `e2e` (`./scripts/e2e`, run by the tester; the test is a task) | `code-read` | `human` (goes to "Needs human eyes" in the PR).

| AC | Channel | Check that proves it |
|----|---------|----------------------|
| AC-1 | e2e | `./scripts/e2e --slug <slug> --ac AC-1` (task T3) |
| AC-2 | check | `<test name>` |
| AC-4 | e2e | `./scripts/e2e --slug <slug> --ac AC-4`: list shows "Paid" + API read of the invoice has status `paid` (task T4) |
| AC-3 | human | <what a person checks, and why no automated check can> |

## Shared knowledge

<Conventions every task relies on: naming, error handling, shared constants, where things live.>

## Open questions

<`Q-NNN` references from `docs/architecture/questions.md`, or "None".>
````

## Self-review checklist

- [ ] Every `AC-n` from `spec.md` appears in `## Verification` and maps to a task.
- [ ] Each AC uses the cheapest channel that proves it (ADR-0018): `check` (a unit or component test) when the behaviour lives in one unit or component; `e2e` only when the AC needs the running app (navigation between screens, UI and backend together, an integration a unit test would have to fake) and `./scripts/e2e --list` does not exit 3. ACs on one flow share one e2e test. An e2e row for an AC that changes stored data names both the UI assertion and the API read. `human` needs a reason.
- [ ] No placeholders: no "TBD", "TODO", "similar to task N", "add error handling as needed".
- [ ] Every task has files, an `Interfaces` line, `parallel`, and a `done` command that exits 0.
- [ ] Names (types, functions, files) are identical across diagrams, tasks and shared knowledge.
- [ ] Tasks marked `parallel: yes` touch no file in common.
- [ ] A task that needs an account, secret, permission or setting no agent may create names its HA in `needs:` (write the HA first).
- [ ] `stop_list:` names every `night_stop` kind the tasks touch, or says `none`.
- [ ] `./scripts/lessons for <areas>` was run, and every lesson it printed is applied or set aside with a reason under `## Shared knowledge`.

## Rule

If the implementation deviates from `plan.md`, update `plan.md` in the same commit (ADR-0003).

A plan that a night run will build (ADR-0020) is accepted by the PO in the evening: `./scripts/accept specs/<slug>/plan.md`. The night's start check is `./scripts/accept-check specs/<slug>/plan.md`, made once before the build starts; the build's own edits to `plan.md` afterwards are expected and stop nothing.

- Every task has a `tier:` (`light`, `standard`, `heavy`; the table is in `.claude/agents/product-owner.md`, "Model tiers"). Take the lowest tier whose description fits; when unsure between two, take the lower one, because a failed check moves the task up by itself.
