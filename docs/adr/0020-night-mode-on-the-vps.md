---
status: accepted
date: 2026-11-10
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-027; PO in chat 2026-11-10 ("yes to Q-027, use the VPS, write the ADR"; night-mode request; "it [main] should be always protected"; "in the morning I want to have structured PRs to check (with explained merging order)"); Q-032 (open); https://code.claude.com/docs/en/settings-reference (`permissions.denyInsteadOfPrompting`, `permissions.disableBypassPermissionsMode`, read 2026-11-10); https://code.claude.com/docs/en/settings (precedence of `--settings`, read 2026-11-10)
supersedes: [0019 (partly: night sessions run on the VPS, not on the MacBook)]
---
# 0020. Night mode: unattended runs on the VPS, no prompts by denial, structured PRs in the morning

Partly superseded by [ADR-0021](0021-agents-merge-feature-prs-into-develop.md) (2026-11-17): a night may merge a feature PR into `develop` through the merge gate (Decisions 1, 5 and 7); the night report lists the merged PRs and orders only those that wait for the PO (Decision 9); a ruleset on `develop` requires status checks, not an approval (Decision 6b). `main` and its promotion are unchanged.

Changes [ADR-0006](0006-goal.md): night mode and event triggers move from "Out of scope" into scope (`docs/goal.md`). Amends [ADR-0019](0019-remote-agent-host.md) (host) and, for night runs only, [ADR-0010](0010-plan-written-by-build-session.md) (see Decision 7). Keeps [ADR-0003](0003-sdlc-artifact-chain.md), [ADR-0007](0007-full-automation-github-source-of-truth.md) and [ADR-0012](0012-rule-changes-in-maintenance-runs.md) in force without change.

## Context
- Q-027 asked whether one automatic trigger (a merged PR starts the retro, RP-007) may come into scope. The PO answered "yes to Q-027" and in the same message asked for a **night mode**: "I can set a goal and agents will work autonomously for a long time, no permission needed." The PO confirmed this is a yes wider than the single trigger.
- The PO chose the host: "use the VPS".
- The PO set two requirements: `main` "should be always protected", and "in the morning I want to have structured PRs to check (with explained merging order)".
- Today every unattended stop point is a prompt: `push-guard.sh` and `gh-guard.sh` answer `ask`, and `.claude/settings.json` has 7 `ask` rules (`gh pr merge`, `gh repo create`, `gh issue delete`, `gh issue transfer`, `git config`, `gh alias`, `gh extension`). A prompt at night means the session waits until morning.
- `main` has no server-side protection. HA-013 cannot be done as written: the rulesets API answers 403 "Upgrade to GitHub Pro or make this repository public" on the current plan. When agents push with the PO's own token, nothing on the server stops a merge or a push to `main`; only the local hooks do.
- Other gaps found today: `./scripts/check` is a stub that always exits 0, so an unattended night would pass everything; ADR-0008's cost limit is text only; `stop-check.sh` ignores `stop_hook_active`; `po-gate.sh` blocks all code while any referenced question is open (its line 4 says so); the ≤30% context rule needs a human to paste a `/wrap` prompt; the repo secret `CLAUDE_CODE_OAUTH_TOKEN` (used by `claude.yml` and by RP-007) is not set.
- Claude Code has a native key for unattended sessions: `permissions.denyInsteadOfPrompting` (v2.1.319+, user or managed settings or `--settings`, not a repo file). The docs: "Claude Code denies a tool call that would otherwise wait on a prompt, and the turn continues." A call still goes ahead when an allow rule or auto mode's classifier approves it. After 20 refusals in a row with no work in between, the turn stops.

## Decision

### 1. Scope (Q-027, answer A widened)
- **In scope:**
  - **Night mode:** the PO sets a goal in the evening; a `product-owner` session works on it unattended on the VPS until the goal's time limit ends.
  - **Event triggers:** a GitHub event may start a bounded agent job that stays inside the chain, for example "a merged PR starts the retro" (RP-007). Each trigger still comes in through its own rule proposal and PO acceptance (RP-007 is Q-028).
- **Still out of scope:**
  - A second orchestrator or runtime next to `product-owner` and the board: Cezar (`docs/sources.md` §2, rejected in ADR-0019), orka's `chain`, a task queue outside GitHub. They could start work that skips intent → spec → plan (ADR-0003).
  - Any trigger or night step that merges, pushes to `main`, applies a rule proposal, or starts build work without a PO-accepted `plan.md`.
  - Time-based starts of build work (cron) without a goal set by the PO. Not asked for; needs its own decision.

### 2. Host (PO: "use the VPS")
- Night sessions run on the private VPS from ADR-0019 option D, as the `claude` user (no sudo), inside herdr.
- Day sessions stay on the MacBook (ADR-0019 unchanged for them). The VPS has no iOS simulator, so a night cannot run mobile e2e tests; such a PR stays a draft with the tester step open, and the morning summary says so.
- The PO's own GitHub token is never on the VPS. Agents there use their own identity (Decision 6b).

### 3. `main` is always protected on the server (PO: "it should be always protected")
- This is a requirement for day and night, not only for night mode: a ruleset on `main` blocks direct pushes, force pushes and deletion, and requires a pull request, so a missed or bypassed local hook cannot change `main`.
- **Open: only the means.** The current plan refuses rulesets on a private repo. GitHub Pro or a public repo is the PO's choice: [Q-032](../architecture/questions.md). HA-013 sets the ruleset up once Q-032 is answered.
- **Night mode does not run its first night until the ruleset is live** and a test push to `main` from the agent identity is refused by the server.
- **Amended 2026-11-13 for the day-work phase only ([Q-040](../architecture/questions.md) A; PO: "we want to skip buying Pro if it is not mandatory ... main is protected enough"):**
  - `develop` is the default branch and the agents' trunk. Agent PRs target it; the PO promotes `develop` to `main` by hand after verifying, with a merge commit (linear history is off on `main`).
  - The ruleset on `main` exists (restrict deletions, block force pushes, require a pull request, no bypass) but GitHub Free does not enforce it on a private repo. Until it does, `main` rests on the local hooks, the push guard and the rule that agents never merge or push to it. That is accepted for supervised day work only.
  - The night-mode condition above does not change: no unattended night before the server enforces the ruleset (GitHub Pro, [Q-032](../architecture/questions.md) A) and a test push to `main` is refused.
  - **Amended 2026-11-17 ([Q-043](../architecture/questions.md); PO: "why do we need github pro? imo it is optional"):** GitHub Pro is optional, for nights too. The server-side ruleset is no longer a night precondition. The night rests on the local hooks, the push guard and the agents' trunk being `develop`, plus two cheaper controls that work on GitHub Free: an alert workflow that opens an issue on any push to `main` not made by the PO and on any force push or branch deletion (detection, not prevention), and a nightly mirror of the repo, so nothing can be lost (HA-026). Accepted because every agent write lands on `develop`, never `main`, a bad commit there is one revert, and git history survives in every clone. Buying Pro later and doing HA-013 and HA-024 still adds the server-side wall; nothing depends on it.
  - `scripts/lib/factory.sh` `trunk_ref` follows origin's default branch, so the baseline check, `verdict`, `stop-list` and the stop hook use `develop` with no code change. The wording in `CLAUDE.md`, `github-writing.md` and `git-flow` still says `main` and was fixed in RP-024.

### 4. No prompts, by denial, never by bypass
- A night session starts as `claude --permission-mode auto --agent product-owner --settings <night settings file>`. Never `bypassPermissions` or `--dangerously-skip-permissions`.
- Everything that answers "ask" in the day answers "deny" at night, so nothing waits for a human and a denied call does not stall the session. The night settings file sets `permissions.denyInsteadOfPrompting: true`, which does this natively for ask rules and prompts. Whether it also turns a hook's `ask` into a deny is not documented (experiment E1), so the hooks are changed to deny explicitly at night (follow-ups 1 and 2).
- The VPS's managed settings set `permissions.disableBypassPermissionsMode: "disable"`, so bypass mode cannot be entered there at all (HA-020).

### 5. What must be impossible at night, not asked about
Merge; push to `main`; force push; branch deletion; reading secrets or credentials; edits to `.claude/**`, `CLAUDE.md` and `REVIEW.md`. ADR-0007 and ADR-0012 stay in force: a night never applies a rule proposal and never creates or touches `.claude/.maintenance`. Because the PO may have touched the marker in the evening, a night does not start while the marker is less than 2 hours old.

### 6. Layers
- **(a) Local, on the VPS:**
  - `push-guard.sh` and `gh-guard.sh` return `deny` for the reserved cases at night (follow-ups 1, 2);
  - the 7 `ask` rules in `.claude/settings.json` never prompt at night: `denyInsteadOfPrompting` denies them, and the night settings file repeats them as `deny` rules;
  - the night settings file is kept outside the repo, owned by the admin user and read-only for `claude`, and also sets `sandbox.allowUnsandboxedCommands: false` and `sandbox.failIfUnavailable: true` (HA-020).
- **(b) Server, on GitHub:**
  - the ruleset on `main` (Decision 3, waits on Q-032);
  - a separate agent identity (HA-019): a bot account with the Write role (recommended), or a fine-grained token limited to this repo. It gets Contents, Pull requests and Issues write, the board, and no Administration and no Workflows. A token with Contents write can probably merge a PR (community sources; experiment E7), so the identity alone does not stop a merge. With a bot account the ruleset can require one approval, and the bot cannot approve its own PR, so the server waits for the PO before any merge.

### 7. What a night builds
- Only work with a PO-accepted `plan.md` (ADR-0003 unchanged).
- The evening is when the PO accepts intents, specs and plans and sets the night's goal. Leaving plan mode is itself an approval, so for night work the plan is written and accepted in the evening, and the night's Build session starts from the accepted file. This is the only change to ADR-0010: plan and build happen in two sessions, with `plan.md` on disk as the hand-over.
- The night runs build → draft PR → review → design QA (UI) → verify → test (when the VPS can run `./scripts/e2e`). It marks a PR ready only when the normal rules say so. Nothing merges.
- **Independent PRs first.** Each feature lands as its own PR off `develop`. A PR is stacked on another PR's branch only when its code truly needs the other change; stacking is what makes a merge order necessary, so the night keeps it rare.

### 8. Questions do not block the night
An agent that needs a product call files it with `/po-question`, marks the spot in `spec.md`, parks that feature, and moves to the next item. `po-gate.sh` blocks all code while any referenced question is open; it must block only the feature the question belongs to, for example by the slug of the current branch (follow-up 4). ADR-0004 is unchanged: a reversible question whose `sla_hours` (48) runs out during a night takes its default, and the morning summary says so.

### 9. The morning: structured PRs with an explained merge order (PO: "structured PRs to check (with explained merging order)")
- **The PRs are the deliverable.** Every night PR uses the PR body from `.claude/rules/github-writing.md`: What changed, Why, How to verify, Affected areas, Verified automatically, Needs human eyes, Agent context.
- **Dependencies live in each PR, in the existing `**Blocked by:**` field.** A night PR body gets the same `**Blocked by:**` list as an issue: `- #N — <why>` for each PR that must merge first (the code needs it, or it is stacked on that PR's branch), or `- None.` when the PR is independent. This is the one home of each dependency, and agents already parse this format.
- **The order lives in one morning summary: a GitHub issue per night** (ADR-0007: work lives on GitHub), title `Night report <YYYY-MM-DD>`, label `night-report`, shape per `github-writing.md` (human section first, Agent context collapsed). It lists:
  1. the night's goal;
  2. every PR from the night in merge order, one line each: position, PR link, "independent" or "after #N", and a one-line reason (a dependency from `**Blocked by:**`, or a softer one such as "both change the same file; merging #12 first avoids a conflict in #14");
  3. parked questions (links to the `needs-po-decision` issues or `Q-NNN`);
  4. failures and stopped tasks (where each stopped and why), PRs left as drafts and why (for example "mobile tests need the MacBook");
  5. defaults taken under ADR-0004, if any;
  6. in Agent context: the run metrics per feature, quoted from `specs/<slug>/run.md` with links (`run.md` stays their home: `permission_prompts`, `human_interventions`, `review_rounds`, `verifier`, `tester`, `cost_usd`) plus the night's denial count (K1 and K5).
- The issue is opened when the night starts and updated after each item, so a crash still leaves a partial report. GitHub notifies the PO's phone. The PO closes it after reading. `docs/status.md` stays the status of the factory build, not of nights.
- After the PO merges a lower PR of a stack, the next session updates the PR above it by merging `main` into its branch (no rebase, because a rebase needs a force push).
- Changing the PR body format is a rule change (`github-writing.md`), so it is follow-up 6, not done here.

### 10. Keeping it going and stopping it
- **Goal:** the night session runs under a bounded goal (`/goal` with a time or turn limit). It ends when the goal is met or the limit is reached.
- **Per task:** a time cap per task; the existing loop limits (2 review rounds, 2 tester rounds, 3 failed attempts) stay; the review ceiling proposed separately today (the same cause key failing two rounds forces a recorded strategy change) applies.
- **Stop hook:** `stop-check.sh` must honour `stop_hook_active` so it cannot loop (follow-up 5).
- **Cost: a known gap.** ADR-0008's per-task limit is still text only. `--max-budget-usd` exists only in headless (`-p`) runs, so an interactive night is bounded only by the goal's time limit and the subscription's usage limits. If `--agent product-owner` works with `-p` (experiment E2), night steps can run headless with a dollar cap; until then the gap stays and the morning summary reports the cost from `run.md`.
- **Refusal stop:** after 20 refused calls in a row the turn stops (docs). That is a useful brake, and the night must be able to continue with the next item after it (experiment E8).

### 11. Context
The ≤30% rule and the `/wrap` hand-off today need a human to paste a prompt. Night mode depends on an automatic hand-off to a fresh session: [RP-011](../architecture/rule-proposals.md) proposes the context hook, and its choice B (a launcher starts the successor session, at most 3 hand-offs per task) is the variant a night needs. RP-011 is decided on its own; this ADR only records the dependency.

## Rejected alternatives
- **Approval bypass with no sandbox** (`--dangerously-skip-permissions`), as in the `limen` repo. Its own retro records agents printing secrets, and it has no token or dollar cap. Denial keeps every guard in place; bypass removes them.
- **Keep "ask" and let the session wait for the morning.** One prompt stops the whole night.
- **Night sessions on the MacBook.** The PO chose the VPS; the MacBook would have to stay awake and hold the PO's own credentials during an unattended run.
- **Local hooks as the only protection of `main`.** The PO wants `main` always protected; a hook can be missed, mis-parsed or bypassed.
- **A separate night queue or orchestrator (Cezar, orka `chain`).** It would bypass the board and could skip intent → spec → plan. Night mode reuses `product-owner` and the board.
- **One morning report that also holds each PR's dependencies.** That would give a dependency two homes. The PR's `**Blocked by:**` is the home; the report only orders and explains.
- **Stacking every night PR on the previous one.** It forces a strict merge order and conflicts when the PO declines one PR. Independent PRs off `develop` are the default.

## Consequences
- `docs/goal.md` changes in the same commit (scope, and a note on K1 at night).
- ADR-0019 stays accepted; a pointer line names this ADR. The VPS's "costs money and has to be rebuilt by hand" (ADR-0019) is accepted for night use.
- K1 at night: nothing prompts, so `count-prompts.sh` sees nothing; denials replace prompts and must be counted (follow-up 9, experiment E10). K5 still counts zero pushes to `main` and zero merges without the PO; the server now enforces it too.
- More human setup: HA-018 (VPS), HA-019 (agent identity), HA-020 (lock and night settings file), HA-013 (ruleset, after Q-032).
- A night is only as good as `./scripts/check`. With the stub, a night would report everything green. The first real feature and stack must come first.
- Agents on the VPS act as the bot (or the scoped token), so commits and PRs show a different author from the PO.

## Required follow-ups (each becomes a rule proposal, `RP-NNN`, applied in a maintenance run after PO acceptance; ADR-0012)
1. `.claude/hooks/push-guard.sh`: at night (a variable set only by the night settings file's `env`, for example `FACTORY_NIGHT=1`), the reserved cases return `deny` instead of `ask`; cases added to `test-hooks.sh`.
2. `.claude/hooks/gh-guard.sh`: the same for every case that returns `ask` today.
3. `.claude/hooks/protect-infra.sh` or the night start check: a night refuses to start while `.claude/.maintenance` is less than 2 hours old.
4. `.claude/hooks/po-gate.sh`: block code only for the feature whose `spec.md` names the open question (for example, the slug of the current branch), not all code.
5. `.claude/hooks/stop-check.sh`: honour `stop_hook_active` (exit 0 when it is true).
6. `.claude/rules/github-writing.md`: the PR body gets the `**Blocked by:**` list (PR dependencies, `- None.` when independent); a new "Issue body: night report" with the fields in Decision 9; the stacking rule (Decision 7) and "merge `main` into a stacked branch, never rebase".
7. `.claude/agents/product-owner.md`: a "Night mode" section: start checks (ruleset live, agent identity is the bot, `./scripts/check` is not the stub, marker age), only items with an accepted `plan.md`, independent items first, parking on questions, per-task time cap, the night report issue updated after each item, never apply an RP, ADR-0004 defaults reported.
8. The review ceiling (same cause key two rounds → recorded strategy change), proposed separately today.
9. K1 at night: a hook or log that counts denials, and the matching sentence for `docs/goal.md` K1 once the mechanism is known.
10. RP-011 with choice B (automatic successor session) for night runs.
11. `CLAUDE.md` "Process": one line naming night mode and ADR-0020.
- Not a rule change, done after the experiments: a "Night session on the VPS" section in `docs/setup.md` with the exact start command.

## Preconditions before the first night
- [ ] HA-026: the alert workflow and the nightly mirror are in place, and a test force push to a throwaway branch opens an alert issue (Q-043: replaces "HA-013 done"; HA-013 is optional).
- [ ] HA-019: the agent identity exists and is the only GitHub login on the VPS.
- [ ] HA-018: the VPS is ready (Claude Code logged in as `claude`, herdr, repo cloned, sandbox works).
- [ ] HA-020: bypass mode locked in managed settings; the night settings file in place and read-only for `claude`.
- [ ] A real `./scripts/check` (needs the first real feature and stack).
- [ ] Follow-ups 1–7, 9 and 10 accepted by the PO and applied in a maintenance run.
- [ ] Experiments E1–E11 run, results written to `docs/research/`.
- [ ] One short supervised trial night (1–2 hours, one accepted plan) while the PO can look in.
- For event triggers that run in GitHub Actions (RP-007), not for the VPS night: the repo secret `CLAUDE_CODE_OAUTH_TOKEN` is set.

## Experiments (technical; settled by running them, not by asking)
- **E1:** under `--permission-mode auto` with `denyInsteadOfPrompting: true`, does a `PreToolUse` hook's `ask` become a deny, or still prompt? (Not documented.)
- **E2:** does `claude -p --agent product-owner` work, and does `--max-budget-usd` then stop it?
- **E3:** the Stop hook: is there a cap of 8 continuations, and what does the session do when it is reached?
- **E4:** the effective permissions on each host: the PO's global `~/.claude/settings.json` and `~/.claude/hooks/block-remote-git.sh` on the MacBook (not yet read), and the `claude` user's `~/.claude/` on the VPS, which has neither unless installed.
- **E5:** is a `--settings` file reloaded when it changes during a session, and can the session write to it (it should not be able to)?
- **E6:** the sandbox on the VPS (Linux): does it start with `failIfUnavailable: true`, and does `gh` (excluded from the sandbox) work with the agent identity?
- **E7:** the agent identity: can a fine-grained token reach the user-owned board (Projects)? Can a token with Contents write merge a PR? Does the ruleset's required approval stop the bot's merge?
- **E8:** after the 20-refusals stop, does the bounded goal carry on with the next item?
- **E9:** does `/goal` with a time limit keep running in a detached herdr pane and stop at the limit?
- **E10:** which hook or log sees a call denied by `denyInsteadOfPrompting` (for the K1 denial count)?
- **E11:** the path syntax of `Edit`/`Write` deny rules for `.claude/**`, `CLAUDE.md` and `REVIEW.md` in a `--settings` file kept outside the repo.
