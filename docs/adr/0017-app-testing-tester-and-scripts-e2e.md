---
status: accepted
date: 2026-11-04
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-017, Q-018, Q-019, Q-020, Q-021, Q-022 (PO, 2026-11-04: „go with recommended. don't overcomplicate. it should be token efficient as well. skip detox.”), docs/research/2026-11-04-qa-agent-draft.md
supersedes: []
---
# 0017. App testing: the `tester` agent and `./scripts/e2e`

Partly superseded by [ADR-0021](0021-agents-merge-feature-prs-into-develop.md) (2026-11-17): the chain ends with the merge gate and an agent merge into `develop`, and `human` rows (Q-021 A) are checked before `develop` is promoted to `main`, through a `check-before-main` issue.

Changes [ADR-0006](0006-goal.md): browser verification, E2E tests and the QA handoff move from "Out of scope" to in scope.

## Context
The only proof that the code works was `./scripts/check`, and the `verifier` never runs the app. A change could pass every AC and break the screen next to it. Details, sources and the tool comparison are in the [draft](../research/2026-11-04-qa-agent-draft.md).

## Decision
- Q-017: a new `tester` agent (read-only) with its own loop, separate from the `verifier`. The verifier keeps the `check` and `code-read` rows; the `e2e` rows belong to the tester.
- Q-018: the `coder` writes e2e tests as plan tasks, tagged `<slug>:AC-n` and `area:<x>`. The tester does not write them; missing coverage is a `MISSING_TEST` finding for the coder.
- Q-019: the tester's scope is the **Affected areas** table in the PR description. The coder writes it, the verifier corrects it (`affected_areas:`), and `product-owner` applies the corrections before the tester. Nothing outside these areas.
- Q-020 A: a new stack adapter `./scripts/e2e` (contract in part A of the draft). Default tools when the stack is chosen: mobile Maestro (tests) + agent-device (snapshot), web Playwright Test (tests) + playwright-cli (snapshot). The rules never name the tool.
- Q-021 A: a row with the `human` channel does not block `verified`; it goes to "Needs human eyes" in the PR, and the PO checks it before the merge.
- Q-022: the PR opens as a draft right after the build (the PR description is the only home of Affected areas, ADR-0007) and is marked ready when the tester returns `passed`.
- The chain: build → draft PR → review → design QA (UI) → verify → test (tester) → PR ready → merge (human). When `./scripts/e2e` returns 3 (not configured), the tester is not called.
- The tester loop: `failed` → a fresh coder with the findings → reviewer → verifier → tester; at most 2 rounds, then `/plan` and a report to the PO. `blocked` → an HA entry.

## Rejected alternatives
- Extending the verifier to run the app. The PO wants a separate loop; one checker per row.
- The tester writing tests. Maker ≠ checker, and fewer tokens.
- Clicking through MCP (Playwright MCP, mobile-mcp) as the main path, Callstack/TesterArmy e2e, Appium, Detox. Reasons are in the draft ("Not taken").

## Consequences
- `docs/goal.md` updated in the same commit (chain, role mapping, scope, K3/K4).
- One extra agent call per change, only when e2e is configured. The e2e tests run without model calls.
- Until the maintenance run (ADR-0012), none of this works. The run applies:
  - part A: `scripts/e2e` (stub, exit 3) and `.e2e/` in `.gitignore`;
  - part B: `.claude/agents/tester.md` and the change to the "No browser…" rule in `.claude/agents/verifier.md`;
  - part C: `.claude/skills/e2e-tests/SKILL.md`;
  - part D: the `## Verification` table with the channel in `.claude/skills/plan/SKILL.md`;
  - part E: Affected areas, Verified automatically, Needs human eyes and the draft PR in `.claude/rules/github-writing.md`, and the Affected areas phrase in `.claude/agents/coder.md`;
  - part F: `./scripts/e2e` in "Commands" in `CLAUDE.md`, `tester` in "Roles" ("No checker edits code"), the tester in the process line;
  - "Chain placement and loop": the routing rows, the tester loop and the `tester:` field in `run.md` in `.claude/agents/product-owner.md`.
- The source rows from the draft go to `docs/sources.md` §2 in the same PR (it is not a rules file).
