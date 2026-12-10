# Manual

How to set up the factory and work with it as the Project Owner (PO). For what the factory is, see [README.md](README.md).

## 1. One-time setup

Follow [docs/setup.md](docs/setup.md). In short:
1. In `~/.claude/settings.json`, set `"permissions": { "defaultMode": "auto" }` (fewer prompts) and optionally `"remoteControlAtStartup": true` (control from your phone).
2. `gh auth login`, then `gh auth refresh -s project`.
3. Trust the folder and run `/pstack:setup-pstack`.
4. Work through every open entry in [`human-actions.md`](human-actions.md). Agents cannot loosen their own permissions, so these need you. The fastest way: `claude --permission-mode default`, then ask it to do the open HA entries, and approve each edit.

## 2. Starting a new product from this template

1. Copy the repo.
2. Delete the factory's own history: `docs/inputs/*`, `docs/research/*`, `docs/superpowers/`. Clear `docs/architecture/questions.md` down to its headings. Keep `docs/adr/`.
3. Fill in `factory/project-owner.yaml` (name, GitHub handle, board, channel, SLA, cost limit).
4. Replace the stubs in `scripts/check` and `scripts/format` with your stack's commands. Contract: exit 0 = OK.
5. Optional: add path-scoped rules for your stack in `.claude/rules/*.md`.

## 3. Daily use

Start the orchestrator in the repo:

```bash
claude --agent product-owner
```

Then give it a goal in plain language, e.g. "Users should be able to reset their password". The `product-owner` agent:
1. Interviews you and writes `intent/<slug>.md` (`/intent`). **You accept it.**
2. Writes `specs/<slug>/spec.md` with numbered acceptance criteria (`/spec`). **You accept it.**
3. Writes `specs/<slug>/plan.md` and builds it with `coder` agents.
4. Opens a draft PR with `Closes #N`, then runs `reviewer`, `verifier` and, when `./scripts/e2e` is configured, `tester`, and fixes what they find.
5. Marks the PR ready and merges it into `develop` when the merge gate passes, with a comment that shows the evidence (each acceptance criterion and the check that proved it). What only a person can check goes into a `check-before-main` issue: **you check those before promoting `develop` to `main`.** A PR that changes the factory itself or a risky kind of change (`night_stop`) waits for your merge.
6. Ends with a short report: what shipped, what is blocked, what needs you.

Every run starts fresh from disk. State lives in `docs/status.md`, `docs/architecture/questions.md` and GitHub, never only in the chat.

## 4. What needs you

| You see | Where | What to do |
|---|---|---|
| A question (Q-NNN) | `docs/architecture/questions.md` (or a GitHub issue labelled `needs-po-decision` when `channel: github`) | Fill in **Answer:**. One letter is enough. |
| A human action (HA-NNN) | `human-actions.md` | Do the change, check "Done when", tick it and move it to **Done**. |
| An intent, spec or design to accept | `intent/<slug>.md`, `specs/<slug>/spec.md`, `specs/<slug>/design.md` | Read it, then accept it in your own terminal, not through the agent: `./scripts/accept <file>`. Then tell the agent (or say what to change). The command writes your name, the date and a fingerprint of the text into the file. If the file is edited later, the acceptance is void and you are asked again. Until RP-014 is applied, telling the agent still works; after that only the command counts. This is a guard against agent mistakes, not a lock: the mark is kept in a file that agents can write, so it cannot prove that it was you. [Q-033](docs/architecture/questions.md) decides whether you can also type `accept <file>` in the session, and whether a real lock (your approval on GitHub, checked against your account) is built once agents have their own GitHub identity. |
| A push prompt | terminal | Approve if it pushes a feature branch you expect. |
| An open PR that waits for you (it changes a protected path or touches a `night_stop` kind) | GitHub | Review, mark it ready and merge. Agents merge every other PR into `develop` through the merge gate (ADR-0021). |
| A `check-before-main` issue | GitHub | Do its steps before you promote `develop` to `main`. |
| A task over the cost limit | a question | Continue with a new limit, or drop it ([ADR-0008](docs/adr/0008-task-cost-limit.md)). |

**Product calls are always yours:** user-facing behaviour, UX and copy, business rules, scope, priority (`product_calls` in `factory/project-owner.yaml`). Agents never guess these. Technical questions are settled by agents with an experiment.

**If you don't answer** within `sla_hours`: a reversible question takes the recommended option and you are told; an irreversible one stays blocked and is raised again ([ADR-0004](docs/adr/0004-po-unanswered-default.md)).

## 5. Bugs

Open a GitHub issue with the bug form (`.github/ISSUE_TEMPLATE/bug.yml`), or tell the `product-owner`. The flow: reproduce → failing test → fix → draft PR → review → verify → test (`tester`) → PR ready.

## 6. Changing the factory's rules

Rules are `.claude/**`, `CLAUDE.md` and `REVIEW.md`. Agents never change them during normal work. They write a proposal to `docs/architecture/rule-proposals.md` and ask you with `/po-question`. To apply accepted proposals ([ADR-0012](docs/adr/0012-rule-changes-in-maintenance-runs.md), [ADR-0015](docs/adr/0015-harness-improvements-batch-1.md)):

1. `touch .claude/.maintenance` (in a session: `! touch .claude/.maintenance`). It opens the run for 2 hours; touch it again to extend.
2. Simplify ([ADR-0023](docs/adr/0023-simplify-step-in-maintenance-runs.md)). The session looks for rules that cost more than they catch, from data only:
   - `./scripts/scoreboard`: the trend lines, `cost/AC` first.
   - `docs/architecture/rule-proposals.md`: every `applied` entry whose **Effect** is `no effect`.
   - `./scripts/scoreboard --repeats 1 | grep overbuilt:`: every step, check or rule a run marked as wasted (RP-034).
   - The `## Lessons` of the last closed runs: a lesson that a step was not needed, and one lesson repeated across runs (a rule should say it once).
   - `wc -w CLAUDE.md REVIEW.md .claude/agents/*.md .claude/skills/*/SKILL.md`: the words agents load. A fact written in two of these files has one home too many.

   For each candidate, at most 5 per run, it writes an `RP-NNN` that deletes, merges or shortens rule text, or makes a model tier cheaper; its **With** is shorter than its **Replace**. **Evidence:** what shows the rule costs more than it catches. **Expected effect:** `cost/AC down`, with `rounds/AC` and `bugs/AC` not rising; for a text cut, add the `wc -w` total before and after. It asks the PO with `/po-question` (A apply, B reject); the PO answers in this session and step 3 applies what is accepted. Never cut a guard hook, a PO gate, a secrets or protected-path check, or a rule an ADR requires (that needs a new ADR first). No candidate: say `simplify: nothing to cut` in the report.
3. Run a session that applies every `accepted` entry in `docs/architecture/rule-proposals.md`, one commit each, and sets the entry to `applied (<sha>)`; fill the entry's **Baseline** from `./scripts/scoreboard` before applying it. A hook that an entry names under `scripts/staged-hooks/` is moved into `.claude/hooks/` with `git mv`, as the entry says. If an entry's **Replace** text no longer matches the file, the session sets it back to `proposed` with a note.
4. Reconcile: if the new text contradicts an older rule (the entry's **Contradicts** field, plus a grep of the rule files for the same topic), rewrite or delete the older rule in the same commit and quote the entry's evidence in the commit message. Two rules that disagree never stay side by side.
5. `bash .claude/hooks/test-hooks.sh` and `./scripts/tests/run.sh` must be all ok.
6. Nothing to clean up: 2 hours after the last touch the marker stops counting and the rules are locked again. `rm .claude/.maintenance` closes the run sooner.

New decisions are recorded as ADRs in `docs/adr/` by the `architect` agent.

## 7. Useful commands

| Command | What it does |
|---|---|
| `./scripts/check` | Build, lint and test. Must pass before any task is done. |
| `./scripts/format` | Format the code. |
| `./scripts/e2e` | End-to-end tests on the running app (`--list`, `doctor`, `snapshot`). A stub (exit 3) until a stack is chosen. |
| `./scripts/check-baseline` | When the check fails: is the failure new on this branch (`fail new`), was the same failure already there (`fail pre-existing`), or can it not tell (`fail unclear`: it names two output files to compare). |
| `./scripts/verdict` | `stamp` names the exact change a checker judged. `ready` says whether a PR may be marked ready; a verdict on an older version of the change does not count, and a PR that changes code needs recorded verdicts, a bug fix too. `stall` says whether the same failure came back twice in a row. |
| `./scripts/accept <file>` | **Yours only.** Accepts an intent, spec or design. Refuses to run inside an agent session. A guard, not a lock (§4). |
| `./scripts/accept-check <file>` | Is the file accepted by you and unchanged since: `accepted`, `void` or `not accepted`. |
| `./scripts/lessons` | `for <area>` prints the one-line lessons that earlier features left for that area; `add` records one. |
| `./scripts/feature-map stale` | Lists shipped acceptance criteria whose proof (a test and the code under it) changed since it was last verified. |
| `./scripts/tests/run.sh` | Self-test of the six scripts above and of the hooks that call them. |
| `bash .claude/hooks/test-hooks.sh` | Self-test of the guard-rail hooks. |
| `/wrap` | Optional, your own skill. The agents hand off by themselves: past 30% of the context window they finish the current task, write `docs/status.md` and stop; you start the next session with `claude --agent product-owner` (RP-011). |
| `/fewer-permission-prompts` | Every ~5 runs, to trim prompts (review its diff). |

The six scripts from `check-baseline` to `feature-map` work today when you or an agent run them by hand. The agents use them by rule once RP-012 to RP-015 are applied (§6).

## 8. Measuring it

Each change records metrics in `specs/<slug>/run.md` (permission prompts, human interventions, review rounds, verifier result, cost). Targets K1–K6 are in [docs/goal.md](docs/goal.md). `./scripts/scoreboard` shows the closed runs side by side, per acceptance criterion, and whether an applied rule change moved the number it named (`--split <date>`).
