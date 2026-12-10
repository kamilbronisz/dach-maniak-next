---
status: accepted
date: 2026-10-31
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: PO acceptance in chat 2026-10-31 (package A–G), docs/sources.md (super-board, autoharness, The Agentic Startup, Elephant-Goldfish Model), docs/design-tools.md (hallmark, PO chose A), docs/research/2026-10-31-maintenance-run-1-draft.md
supersedes: []
---
# 0015. Harness improvement package for the first maintenance run

## Context
On 2026-10-31 the PO accepted seven improvements collected from five sources in `docs/sources.md` and `docs/design-tools.md`. All of them change `.claude/**` or `CLAUDE.md`, so they go in as one maintenance run (ADR-0012). The exact texts to paste are in `docs/research/2026-10-31-maintenance-run-1-draft.md`. On 2026-10-31 the PO answered both open questions from the draft: O-1 = A (Q-014), O-2 = B (Q-015). The maintenance run made the changes on the branch `feat/designer-hallmark`. The status changes to `accepted` after the merge.

Each item is judged by one test from `docs/goal.md`: does the pipeline become more automatic, more reliable or cheaper. Items A and F concern K2 (less human intervention), C, D and E concern K3 (first-pass quality), and G concerns UI quality from ADR-0013.

## Decision
- **A. Dependencies in a parseable form** (super-board). In the issue body, the line `**Depends on:**` becomes a `**Blocked by:**` list that accepts only items `- #N — why` or the single line `- None.`. In the issue form, the same field is called `Blocked by`. `product-owner` does not route an issue to work if its list contains an open issue. When all blockers are closed, it moves the issue on the board back to Ready.
- **B. Reconciliation rule** (autoharness). If a new rule contradicts an older one, the maintenance run in the same change rewrites or removes the older one and cites the evidence. Two contradicting rules cannot stay side by side. The run procedure has one home, `MANUAL.md` §6. The entry format with the `Contradicts:` field is in `docs/architecture/rule-proposals.md` (item F).
- **C. Register of unknowns and assumptions in `spec.md`** (The Agentic Startup). The section `## Open questions` becomes `## Unknowns and assumptions` with two tables:
  - unknowns: question, what depends on it, route `PO | research`, weight `blocking | shaping | cosmetic`;
  - assumptions `A1…`, cited in the text as `[ASSUMPTION An]`.

  Every default the PO has not seen is a spec defect. An assumption the user can observe goes to the PO as a separate question through the existing mechanism (`/po-question` and `[NEEDS CLARIFICATION: Q-NNN]`). Assumptions are never accepted in bulk or through the mere acceptance of the spec. No new question mechanism appears.
- **D. "Goldfish" review** (Elephant-Goldfish, a fresh-context review from hallmark). `product-owner` does it before the PO accepts `spec.md` and `design.md`, and before the build starts from `plan.md`:
  - it launches a fresh read-only subagent (`Explore`) that gets only the document path and reads only that document and the files it links to;
  - the subagent returns gaps: missing assumptions, unclear ACs, contradictions and risks against the code;
  - the document's author fixes it in one round.

  This is a step in `product-owner.md`, not a new skill, because it has one caller.
- **E. The reviewer remembers rounds** (super-board):
  - Findings have fixed IDs `R1…`, which are not renumbered between rounds.
  - `product-owner` writes each round's report in place of the previous one in `specs/<slug>/review.md`. The reviewer stays read-only.
  - Round 2 starts by re-marking every earlier finding: fixed, not fixed or no longer applies, with `file:line`. The coder's reply "fixed" is not evidence.
  - Before the reviewer reads the coder's summary, it writes 2–4 hypotheses of its own and checks each one.
  - `REVIEW.md` does not change, because it also serves `/code-review` on a PR, where there are no rounds.
- **F. Proposal first, then application** (autoharness):
  - The retro step in `product-owner` writes the correction proposal as an `RP-NNN` entry in `docs/architecture/rule-proposals.md`: target, current text, new text, evidence and `Contradicts:`.
  - The PO decides through `/po-question`. The question only links to the entry, so the content has one home. After the answer, `architect` sets the entry's status instead of writing an ADR, because the record of the decision is the RP entry itself.
  - The maintenance run applies `accepted` entries, and discards `rejected` and outdated ones. Every entry ends with a status and a SHA.
  - ADR-0012 stays in force: the PO still approves the change, and a run with the `.claude/.maintenance` marker makes it.
- **G. hallmark in `design-craft`** (PO chose A). From hallmark we take only what `design-craft` doesn't have yet:
  - anti-"AI look" rules: dimmed neutral colours, an accent below ~5% of the screen, a surface ladder, one filled primary button, field states, instant focus and new "slop tells";
  - the "material" format as a description of the visual direction, with a catalogue of 49 materials from the hallmark index (MIT, pinned commit `4f6a46c`);
  - a design QA step: the designer runs the pinned copy of `sloplint.mjs` when a web UI exists. The copy lives in `.claude/skills/design-craft/sloplint/`. We install nothing as a plugin.
- **Sources rule in `CLAUDE.md`.** Whoever brings in a new outside source adds its row to `docs/sources.md` (for design: `docs/design-tools.md`) in the same PR. The full rule stays in `docs/sources.md`, and `CLAUDE.md` only invokes it.

### Conflicts and how they were resolved
- **F vs ADR-0004.** A rule proposal is a question with `Reversible: yes`. Under ADR-0004, after `sla_hours` it would be accepted by default, without the PO, and that contradicts ADR-0012 ("after PO acceptance"). Resolved: the PO chose A in O-1 (Q-014, 2026-10-31). Questions about `RP-NNN` never pass by default and wait for the PO. We lose no time on this, because the maintenance run needs a human anyway (the marker). In this one point, this ADR narrows ADR-0004; the rule is in `product-owner.md`, section "Unanswered questions".
- **C vs ADR-0004.** There is no conflict here. A question about an assumption with `Reversible: yes` may pass by default after the SLA under ADR-0004. It happens one at a time, though, and the PO is told about it in the report, so the PO has seen the assumption and there is no bulk acceptance. ADR-0004 stays unchanged.
- **C vs the `po-gate` hook.** Every observable assumption opens a question, and `po-gate` blocks code edits across the whole repo while one is open. This is intended, but it increases the number of blocks. If K2 suffers, a change to the scope of `po-gate` goes through a new RP.
- **G vs "copy is a PO call".** Gate 19 from sloplint (em-dash, buzzwords, filler names) concerns copy, which is in `product_calls`. Resolved: the PO chose B in O-2 (Q-015, 2026-10-31). Gate 19 is only a note for the PO, never a `must_fix`, and hallmark's copy rules do not go into design-craft §6.
- **G vs ADR-0013 ("we install nothing, pinned copies").** There is no conflict. A pinned copy of a script in the repo is the same pattern as `web-interface-guidelines.md`. The sandbox does not allow `raw.githubusercontent.com`, so a human downloads the files during the run (HA in the draft).

## Rejected alternatives
- A: leave `Depends on` as free text. Agents can't unblock an issue without guessing.
- B: a separate document for the maintenance procedure. It would be a second home next to `MANUAL.md` §6.
- C: a separate `assumptions.md` file next to the spec. The spec should be one document for acceptance (ADR-0009). Bulk acceptance of assumptions together with the spec is also out, because the PO would sign things they have not read.
- D: a separate `goldfish` skill or agent. There is one caller, so a section in `product-owner.md` is enough. We return to an agent if `Explore` turns out too weak, which an experiment will settle.
- E: giving the reviewer write access to the report. It would break the "checker only reads" rule.
- F: the autoharness plugin. It writes skills itself, which breaks ADR-0012. A separate process where the PO edits a proposal file instead of answering a question is also out, because it would duplicate `/po-question`.
- G: installing hallmark as a plugin or skill, copying the full theme files (up to 8 KB each) and the floor/reflex/finish level system. The levels are already covered by `must_fix` and `nice_to_have`. Downloading sloplint at runtime is also out, because the sandbox does not allow it, and the pinned-copy requirement comes from ADR-0013.

## Consequences
- Changes in `.claude/agents/product-owner.md`, `reviewer.md`, `designer.md`, `architect.md`, `.claude/rules/github-writing.md`, `.claude/skills/spec/SKILL.md`, `.claude/skills/design-craft/**`, `.claude/settings.json` and `CLAUDE.md` go through a maintenance run (ADR-0012). The other files change in the same PR: `.github/ISSUE_TEMPLATE/task.yml`, `MANUAL.md`, `.gitignore`, `docs/architecture/rule-proposals.md`, `docs/sources.md` and `docs/design-tools.md`.
- Before item A, we must check whether board 5 has the options Ready and Blocked in the Status field. If it doesn't, an HA entry is created.
- Before item G, a human downloads and reviews sloplint from the pinned commit. Without Node or without a web UI, design QA writes "sloplint not run" and works as before.
- Every document before acceptance now costs one extra subagent (D). If the task cost grows, it shows in `cost_usd` in `run.md` (ADR-0008).
- The first use of item B is this same run. The lines that replace A, C, E and F (`depends_on`, `Open questions`, the retro "/po-question") are rewritten, not added alongside.
- In `docs/sources.md`, the verdicts for super-board, autoharness, The Agentic Startup and Elephant-Goldfish change to `Adapt`, and in `docs/design-tools.md` hallmark gets the status `Adapted`.
