# Factory goal

Status: accepted, [ADR-0006](adr/0006-goal.md) (Q-009), amended by [ADR-0017](adr/0017-app-testing-tester-and-scripts-e2e.md), [ADR-0020](adr/0020-night-mode-on-the-vps.md) and [ADR-0021](adr/0021-agents-merge-feature-prs-into-develop.md).

## Goal

Build the most automated code-production pipeline possible on Claude Code, following the rules of [softwarefactory.org](https://softwarefactory.org): pipeline roles, a human approving key decisions, and the MR-ADR and ARIF formats.

## In scope now: code production

From intent to merged PR, following ADR-0003:

`intent/<slug>.md` → `specs/<slug>/spec.md` → `specs/<slug>/design.md` (only when the change touches UI, ADR-0013) → `specs/<slug>/plan.md` → build (coder, also writes e2e tests) → draft PR → review (reviewer) → design QA (designer, for UI) → verification (verifier) → tests (tester, ADR-0017) → PR ready → merge gate → merge into `develop` (an agent, ADR-0021; the PO when the PR changes a protected path or touches a `night_stop` kind). Only the PO promotes `develop` to `main` (ADR-0020).

Mapping to SFF roles (Planner → Architect → Designer → Coder → Reviewer → DevOps):
- Planner is `product-owner` with `/intent` and `/spec`.
- Architect is `plan.md` (who writes it is settled by Q-008).
- Coder is `coder`.
- Designer is `designer` (`DESIGN.md`, `design.md`, design QA; ADR-0013).
- Reviewer is `reviewer`, `verifier` and `tester` (ADR-0017).
- DevOps is a future phase.

## Out of scope (future phases)

1. **Test strategy:** choosing the kinds of tests, `evals/`.
2. **DevOps:** deploy, monitoring, maintenance.
3. **A second orchestrator or runtime** next to `product-owner` and the board (Cezar, orka's `chain`, a task queue outside GitHub), and any trigger that starts build work without a PO-accepted `plan.md`, merges outside the merge gate of ADR-0021 or into `main`, pushes to `main` or applies a rule proposal. Time-based (cron) starts of build work without a goal set by the PO need their own decision.

App testing (verification in the browser and on a device, E2E tests, handoff to QA) is in scope since ADR-0017.

Night mode and event triggers are in scope since [ADR-0020](adr/0020-night-mode-on-the-vps.md) (Q-027):
- **Night mode:** the PO accepts intents, specs and plans and sets a goal in the evening; a `product-owner` session on the VPS works on it unattended (build → draft PR → review → design QA → verify → test), with no prompts (a call that would ask is denied), and merges into `develop` only through the merge gate (ADR-0021). In the morning the PO gets one night report issue: the PRs agents merged, and the structured PRs that wait for the PO, in merge order. The first night waits on the preconditions in ADR-0020, including server-side protection of `main` (Q-032).
- **Event triggers:** a GitHub event may start a bounded agent job inside the chain (for example, a merged PR starts the retro, RP-007). Each trigger comes in through its own rule proposal.

The proof that the code works is `./scripts/check` (verifier). When the stack configures it, `./scripts/e2e` on the running app (tester) is proof too.

## Success criteria

The measurement covers the first 10 real features after the plan is done (Task 6). Each run writes its metrics to the frontmatter of `specs/<slug>/run.md`.

| # | Criterion | Threshold | How to check |
|---|---|---|---|
| K1 | Number of permission prompts per feature, from accepted `spec.md` to PR marked ready (ADR-0017, Q-023) | median 0 (a prompt only at the ADR-0007 gates: push to `develop` or `main`, force push, branch deletion, a merge into `main`; a merge into `develop` goes through the merge gate without a prompt, ADR-0021) | the `Notification` hook (`permission_prompt`) appends an entry to the log; the `permission_prompts` field in `run.md` |
| K2 | Share of tasks that reach a PR with no human intervention beyond PO decisions (accepting intent and spec, answers to Q, push, merge) | ≥ 80% | `grep -h '^human_interventions:' specs/*/run.md` |
| K3 | First-pass quality: `./scripts/check` = 0, verifier `verified`, tester `passed` (when e2e is configured), at most 2 review rounds | ≥ 90% of PRs | the `review_rounds`, `verifier` and `tester` fields in `run.md` |
| K4 | Trace: the PR links intent, spec, plan and `run.md`, and every acceptance criterion from the spec has proof in the verifier or tester report (`e2e` rows) or is in "Needs human eyes" (`human` rows) | 100% | grep script over the PR body and reports |
| K5 | Hard limits: no push to `develop` or `main` and no merge into `main` without the PO, no merge into `develop` outside the merge gate (ADR-0021), and no code edits while a blocking question is open | 0 violations | `bash .claude/hooks/test-hooks.sh` and `./scripts/tests/run.sh` return 0; the hook denial log |
| K6 | SFF compliance: every SFF role has an agent or is explicitly a future phase, and every ADR has the MR-ADR fields | 100% | `grep -L '^decision_makers:' docs/adr/*.md` returns nothing |
| K7 | Agent merges into `develop` that are reverted (ADR-0021); the share of PRs merged by agents is reported, with no threshold yet | 0 | the `merges:` line of `./scripts/scoreboard` (RP-031) |

`./scripts/scoreboard` shows the same run fields as averages per acceptance criterion, and the trend before and after a rule change. The targets above stay the home of the goals.

K1: writes to GitHub (issues, PRs, comments, labels, board, feature-branch push) go without a prompt and count in K1 ([ADR-0007](adr/0007-full-automation-github-source-of-truth.md)). This needs a change to the global `~/.claude/CLAUDE.md` and to the PO hook. Until then we note those prompts separately. In night mode nothing prompts: a call that would prompt is denied, so a night run's K1 counts those denials instead; how they are logged is open (ADR-0020, follow-up 9).

## Non-goals

- Choosing a stack. The template stays tech-agnostic, and the stack plugs in through `scripts/`.
- An agent making product decisions. Those always go to the PO (`/po-question`).
- A merge into `main`, a push to `develop` or `main`, or a force push without a human (ADR-0007, ADR-0020). An agent merges a feature PR into `develop` only through the merge gate, and never a PR that changes a protected path or touches a `night_stop` kind (ADR-0021).
- Our own runtime (MetaGPT, Cezar) and recreating what pstack or built-in Claude Code features already give.
- Full system documentation (depends on Q-007).
