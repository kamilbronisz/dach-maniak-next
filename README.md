# Software Factory

A technology-agnostic template for building software with a team of Claude Code agents. Agents write, review and verify the code. The human **Project Owner (PO)** decides how the product behaves and promotes the result from `develop` to `main`.

Goal ([ADR-0006](docs/adr/0006-goal.md), [docs/goal.md](docs/goal.md)): a pipeline from an idea to a merged pull request that runs with as few human interruptions as possible, while every product decision still goes to a human. It follows the role model of [softwarefactory.org](https://softwarefactory.org).

## How it works

Every change goes through a chain of artifacts. Each stage commits its file, and the next stage starts by reading it ([ADR-0003](docs/adr/0003-sdlc-artifact-chain.md)):

```
idea → intent/<slug>.md       (PO accepts)
     → specs/<slug>/spec.md   (PO accepts; numbered acceptance criteria AC-n)
     → specs/<slug>/plan.md   (written in plan mode by the build session)
     → code + tests           (coder)
     → review                 (reviewer, max 2 rounds)
     → verification           (verifier: every AC-n met, code matches plan)
     → app testing            (tester: e2e tests on the running app, when ./scripts/e2e is configured)
     → pull request           (agents merge into develop; the human promotes to main)
```

Agents (`.claude/agents/`):

| Agent | Job |
|---|---|
| `product-owner` | Orchestrator and the only link to the human PO. Runs as the main session. |
| `architect` | Process and structure. Asks the PO questions, writes ADRs. |
| `coder` | Implements `plan.md` tasks, test first. Never verifies its own work. |
| `reviewer` | Read-only review of the diff against `plan.md` and `REVIEW.md`. |
| `verifier` | Read-only check of every acceptance criterion in `spec.md`. |
| `tester` | Read-only QA on the running app through `./scripts/e2e`, limited to the PR's affected areas. |

Guard rails (`.claude/hooks/`, `.claude/settings.json`):
- **No code while a product question is open** (`po-gate`).
- **Every `git push` asks the human** (`push-guard`). An agent merges a PR into `develop` only when the merge gate passes (`merge-gate`); a merge into `main` is always the human's job.
- **A session cannot finish while `./scripts/check` fails** (`stop-check`).
- **Secret files are never read or written** (`protect-secrets`, deny rules, sandbox).
- **Permission prompts are counted** for the K1 metric (`count-prompts`).

## Technology-agnostic

The factory knows nothing about your stack. It only calls three scripts:
- `./scripts/check`: build, lint and test. Exit 0 means OK.
- `./scripts/format`: format the code.
- `./scripts/e2e`: end-to-end tests on the running app. Exit 3 means not configured, and the `tester` is skipped.

All three are stubs today. Replace them when you pick a stack.

## Repo map

| Path | What it holds |
|---|---|
| `CLAUDE.md` | Rules every agent follows |
| `REVIEW.md` | Review passes and severity levels |
| `factory/project-owner.yaml` | Who the PO is, question channel, SLA, cost limit, what counts as a product call |
| `intent/`, `specs/` | Per-change artifacts (created as work starts) |
| `docs/adr/` | Every decision that shaped the factory |
| `docs/architecture/questions.md` | Questions waiting for the PO |
| `docs/status.md` | Current state of the pipeline |
| `docs/goal.md` | Goal and success metrics K1–K6 |
| `docs/design-tools.md` | Every tool the designer uses |
| `docs/sources.md` | Every outside source the factory was built from, and where it landed |
| `docs/setup.md` | One-time setup the repo cannot do for you |
| `human-actions.md` | Tasks only a human can do (permissions, accounts, secrets) |
| `.claude/` | Agents, skills, hooks, rules and settings |
| `scripts/` | The stack adapter |

## Status

Template skeleton done and dry-run once end to end. Not yet used for a real feature: open items in [`human-actions.md`](human-actions.md) block push and PR creation. See [`docs/status.md`](docs/status.md).

## Next

Read [MANUAL.md](MANUAL.md) for how to set it up and use it.
