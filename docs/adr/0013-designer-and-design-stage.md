---
status: accepted
date: 2026-10-31
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: docs/research/2026-10-31-designer-agent-draft.md („Open questions for the PO” 1–4), PO acceptance in chat 2026-10-31 („Zastosuj takie, jakie rekomendujesz” [EN: "Apply the ones you recommend"])
supersedes: [0003 (partially: the artifact chain gets a `design.md` stage between spec and plan)]
---
# 0013. The `designer` agent and the design stage in the chain

## Context
The Designer role from SFF was so far a future phase (`docs/goal.md`). Without it, the coder guesses the look, states and copy, and the reviewer has no reference to compare the UI against. The research `docs/research/2026-10-31-designer-agent-draft.md` assessed google-labs-code/design.md, pbakaus/impeccable, leonxlnx/taste-skill and the Vercel Web Interface Guidelines (all: Adapt) and prepared a draft of the agent and the skill.

## Decision
- A new agent `designer` with three modes:
  1. **design system:** creates and changes `DESIGN.md` (UI kit), optionally mirrored in Figma;
  2. **change design:** writes `specs/<slug>/design.md` for an accepted spec;
  3. **design QA:** checks the built UI against `design.md` and `DESIGN.md`.
  The designer does not write application code. Visual direction, UX and copy are product calls: the designer proposes options, the PO chooses (`/po-question`).
- The chain (changes ADR-0003): `intent/<slug>.md` (PO accepts) → `specs/<slug>/spec.md` (PO accepts) → `specs/<slug>/design.md` (PO accepts; only when the spec touches UI visible to the user) → `specs/<slug>/plan.md` → PR + `REVIEW.md`.
- `DESIGN.md` in the repo root is the only source of truth for the UI kit (Google design.md format, `version: alpha`, with our extensions). Figma is an optional mirror. When they differ, `DESIGN.md` wins, and the designer reports the drift.
- Design QA (mode 3) runs after the reviewer accepts, before the verifier. The designer is then read-only and has at most 1 round; it returns `must_fix` with `file:line`.
- The Google design.md linter (pinned version) goes into `./scripts/check` once we choose a stack.
- The craft rules live in the `design-craft` skill, adapted from impeccable, taste-skill and the Vercel Web Interface Guidelines (a pinned copy in the repo, no download at runtime). None of these repos is installed as a plugin.

## Rejected alternatives
- B) Design without a separate artifact and acceptance, as part of the spec or plan. UX decisions get made silently by the coder.
- B) Figma as the source of truth, `DESIGN.md` generated from Figma. It needs an account and a seat, and agents and hooks don't read Figma as easily as a file in the repo.
- B) No design QA; only the reviewer and verifier check the UI. Nobody compares states, tokens and copy with `design.md`.
- B) No `DESIGN.md` linter in `./scripts/check`. The format rots without a machine check.
- Installing impeccable / taste-skill as plugins: hooks run a binary on every edit, no Figma, they edit code (research, sources table).

## Consequences
- The text of ADR-0003 stays unchanged; read the chain together with this ADR.
- Changes in `.claude/**` and `CLAUDE.md` (the agent `.claude/agents/designer.md`, the skill `.claude/skills/design-craft/SKILL.md`, the chain and roles description in `CLAUDE.md`, the design and design QA steps in `product-owner`, the reviewer's use of `design-craft`) go through a maintenance run (ADR-0012).
- Adding the linter to `./scripts/check` waits for the stack choice.
- Before the first mode 1 run, we need data for `PRODUCT.md` (platform, users, brand, accessibility level, light/dark, languages, Figma); gaps go to the PO as questions.
- The Designer role from SFF has an agent (criterion K6 in `docs/goal.md`).
