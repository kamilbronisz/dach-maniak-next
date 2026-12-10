---
status: accepted
date: 2026-11-17
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: PO in chat 2026-11-17 (request quoted below; four answers on scope, day and night, "Needs human eyes" and branch deletion, each the recommended option); claude-code-starter `.claude/workflows/dev-pr-wf.js` at `2e1a5fa`, merge stage (read 2026-11-17; no licence, ideas only, see `docs/sources.md` §1); https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue (read 2026-11-17); https://cli.github.com/manual/gh_pr_merge (read 2026-11-17); RP-031; Q-041, Q-042 (open)
supersedes: [0007 (partly: Decision 4, `gh pr merge` and branch deletion behind a gate, and rejected alternative C, for a feature PR into `develop`), 0017 (partly: the chain's last step "merge (human)" and Q-021 A "the PO checks it before the merge"), 0020 (partly: Decision 1 "any night step that merges", Decision 5 "merge", Decision 7 "Nothing merges")]
---
# 0021. Agents merge feature PRs into `develop` through a scripted merge gate

Changes [ADR-0006](0006-goal.md) through `docs/goal.md` (chain, night mode, K1, K5, a new K7, the non-goal "merge without a human"). Partly supersedes [ADR-0007](0007-full-automation-github-source-of-truth.md), [ADR-0017](0017-app-testing-tester-and-scripts-e2e.md) and [ADR-0020](0020-night-mode-on-the-vps.md) as listed in the frontmatter. Keeps ADR-0003, ADR-0012 and the `develop` → `main` promotion of ADR-0020 Decision 3 unchanged.

## Context
The PO, on 2026-11-17, verbatim:

> "I don't want to be a bottleneck with meging PRs. can we borrow something more to do it automatically and just return an evidence that it works as intended and covers the plan / ticket + update ticket status (only from feature to develop - never to main)"

> [EN: "I don't want to be the bottleneck for merging PRs. Can we borrow something more so that it happens automatically, and just return evidence that it works as intended and covers the plan and the ticket, and update the ticket status? Only from a feature branch into `develop`, never into `main`."]

The PO then answered four questions in chat, each with the recommended option:
1. **Scope:** every PR into `develop` that passes the gates merges, except a branch that changes a path in `factory/protected-paths` (RP-020) or touches a `night_stop` kind (`./scripts/stop-list`, `factory/project-owner.yaml`, RP-018). Those still wait for the PO.
2. **When:** day and night, the same gates.
3. **"Needs human eyes":** does not block. The PR merges into `develop`, and one follow-up issue lists the steps for the PO to check before `develop` is promoted to `main`.
4. **Branch:** the merged feature branch is deleted after the merge; only that branch, never `develop` or `main`.

What stands today:
- The chain ends "PR ready → the human merges" (`CLAUDE.md` Process, ADR-0017). ADR-0007 Decision 4 keeps `gh pr merge` and deleting branches behind a human gate, and its rejected alternative C says an agent merge "breaks the production gate from the playbook". Since [Q-040](../architecture/questions.md) A (ADR-0020 Decision 3, amended 2026-11-13), `develop` is the trunk and `main` is the PO's release branch, promoted by hand. The production gate is now the promotion to `main`, not the merge into `develop`.
- Before a PR is marked ready, the factory already proves on the exact diff: fresh reviewer, verifier and (with e2e) tester verdicts, accepted intent, spec and design, and no protected path (`./scripts/verdict ready`, RP-013, RP-014, RP-020). It does not look at GitHub: CI, mergeability, review threads, draft state.
- No CI runs on PRs: `.github/workflows/` holds only `claude.yml` and `retro.yml`. `./scripts/check` is still the stub that exits 0 (ADR-0020, Consequences).
- Local blocks on a merge: the `ask` rule `Bash(gh pr merge *)` in `.claude/settings.json`; the PO's global `~/.claude/CLAUDE.md` absolute rule and `~/.claude/hooks/block-remote-git.sh`. The template cannot change the last two (ADR-0007 Decision 4).
- On GitHub Free, rulesets and branch protection are not enforced on a private repo (ADR-0020 Decision 3, amended). The PO chose not to buy Pro for day work (Q-040 A). So the server cannot require CI on `develop` today.
- **The source.** claude-code-starter's PR workflow, merge stage (read at `2e1a5fa`): an agent only collects facts; the JavaScript computes the verdict. Each condition is a record with its name, ok or not, and the actual value, so the report says which one failed and what it found. The conditions: `mergeable` is `MERGEABLE`; `mergeStateStatus` is `CLEAN`; no unresolved fix threads and no threads left for the operator; CI green, with pending counted as not green; a PR with no CI check at all is blocked unless the operator consented; a large last fix round needs its own review. In autonomous mode it then runs `gh pr merge --squash --delete-branch`, and on failure it may not try another strategy or `--admin`.

## Decision

### 1. Scope (PO answers 1, 2 and 4)
- An agent merges a PR whose base is `develop` when the merge gate (Decision 2) passes on the PR's head commit. Day and night, the same gate.
- The gate refuses, and the PR waits for the PO with the reason in "Needs human eyes", when the branch:
  - changes a path in `factory/protected-paths` (RP-020);
  - touches a `night_stop` kind: `./scripts/stop-list` prints a hit or `unknown`, or a `stop_list:` line of the reviewer is not `none` (RP-018). This now holds in the day too: before, a day hit only went into "Needs human eyes".
- Never, by any agent, day or night: a merge into `main` or into any base other than `develop`; a push to `develop` or `main`; a force push; deleting `develop`, `main` or any branch other than the merged PR's own head branch; `gh pr merge --admin` or `--auto`.
- Only the PO promotes `develop` to `main` (ADR-0020 Decision 3, unchanged).

### 2. The merge gate
All conditions must hold on the exact head commit. The gate prints one line per condition, `ok <name>: <actual value>` or `FAIL <name>: <actual value>`, then `merge` (exit 0) or `no merge: <names of the failed conditions>` (exit 1). Exit 3 when it cannot tell (no `gh`, PR not found, no merge-base); a caller counts 3 as `no merge`.

| # | Name | Holds when |
|---|---|---|
| 1 | `base` | The PR's base is `develop`: origin's default branch, and never `main` or `master`. |
| 2 | `head` | The PR's head on GitHub is the commit the gate was given, and its branch is a feature branch: Conventional Branch type `feat`, `fix`, `chore` or `hotfix` (or the aliases `feature`, `bugfix`); never `develop`, `main`, `master` or `release/*`. |
| 3 | `draft` | The PR is not a draft. |
| 4 | `verdicts` | `./scripts/verdict ready --ref <sha> --branch <name> --accepted` prints `ready`: the latest reviewer and verifier verdicts (and the tester's, when e2e is configured) are passes on this diff, and the intent, spec and design are accepted and unchanged since. |
| 5 | `tester` | The latest tester verdict is `passed` on this diff, or `./scripts/e2e` is not configured (exit 3). |
| 6 | `protected` | No changed path matches `factory/protected-paths`. `verdict ready` refuses these too; the gate names them on their own line so the report says why. |
| 7 | `stop-list` | `./scripts/stop-list` prints `none`, and every `stop_list:` line in `specs/<slug>/review.md` at the head is `none`. |
| 8 | `mergeable` | GitHub's `mergeable` is `MERGEABLE`. |
| 9 | `merge state` | GitHub's `mergeStateStatus` is `CLEAN`. |
| 10 | `ci` | The head commit has at least one CI check, and every check is `SUCCESS`, `NEUTRAL` or `SKIPPED`. Pending, failing, or no check at all is `FAIL` ("no CI check on this commit"). |
| 11 | `threads` | No review thread on the PR is unresolved. |
| 12 | `questions` | No `[NEEDS CLARIFICATION` marker in the spec at the head, and no open `needs-po-decision` issue that names the slug, the PR or the issue it closes. |
| 13 | `blocked-by` | Every `#N` in the PR body's `**Blocked by:**` list is closed (an issue) or merged (a PR), so dependent PRs merge in order (ADR-0020 Decision 9). |
| 14 | `up to date` | The tip of `develop` is an ancestor of the head, so CI judged the code as it will land. |
| 15 | `check adapter` | A branch that changes code has a real `./scripts/check` at the head, not the stub. |
| 16 | `feature map` | Every `AC-n` of the spec has a row in `specs/<slug>/feature-map.md` or is in "Needs human eyes", and `./scripts/feature-map stale` names none of these rows. |

- Conditions 1 to 13 come from the PO's brief and the source. Conditions 14, 15 and 16 are agent decisions (reversible):
  - 14: a squash of a stale branch can be green alone and red on `develop`. The cost is one trunk merge (`git-flow: sync`, never a rebase of a pushed branch) and one more CI run when `develop` moved.
  - 15: with the stub, CI and the verifier's check prove nothing (ADR-0020, Consequences). Until a stack exists, only branches that change no code can merge.
  - 16: the PO asked for evidence that the change "covers the plan / ticket". This makes that coverage a check, not only a comment.
- **Borrowed from claude-code-starter (ideas only, in our own words; no licence):** each condition checked on its own and printed with its actual value; no CI at all is not green; pending is not green; the verdict is computed by code because a merge cannot be undone from inside the pipeline; on a failed merge, no other strategy and no `--admin`.
- **Already covered here, not taken:** its review of a large last fix round. Any fix after a pass changes the diff and voids the verdict (RP-013), so the last fix round is always reviewed.
- **Not taken:** its operator consent to merge without CI. With no CI check, an agent does not merge; the PO does. **The difference:** its autonomous mode merges any PR the gate passes, whatever the paths and the base. Ours keeps the PO for protected paths, `night_stop` kinds and `main`.

### 3. Enforcement: a script computes, a hook enforces, the model never judges
- **New factory tool `./scripts/merge-gate <pr> --sha <sha>`** prints the lines of Decision 2. It is not a `verdict merge` subcommand. `scripts/verdict` works offline on git alone, so its tests and the ready gate need no network. The merge gate reads GitHub's state, and it calls `verdict ready` for condition 4.
- **New `PreToolUse` hook `merge-gate.sh` on Bash**, next to `ready-gate.sh`. It reads any `gh pr merge` and refuses unless all of these hold:
  - one plain call that names the PR by number;
  - `--squash`, `--delete-branch` and `--match-head-commit <40-hex sha>` are present;
  - none of `--admin`, `--auto`, `--merge`, `--rebase`, `-R`/`--repo` is present;
  - the PR's base, looked up with `gh pr view` and never taken from the command, is `develop`;
  - the sha is the PR's head on GitHub;
  - `./scripts/merge-gate <pr> --sha <sha>` exits 0.
  It fails closed like `ready-gate.sh`. Other ways to merge are refused by the same hook (amended 2026-11-17, after the review of RP-031 Target 1): a `gh api` call to `pulls/<n>/merge`, a GraphQL `mergePullRequest` or `enablePullRequestAutoMerge` mutation, a `gh alias` that mentions a merge, and any command that mentions a merge of a PR but is not the one plain gated call (a merge nested in `$(…)` or backticks, run by an interpreter, or with its subcommand obfuscated). Out of scope, as for every Bash hook here: a call hidden in a script file, and a client other than `gh` in a command that never names it.
- The `ask` rule `Bash(gh pr merge *)` moves to `allow`: the hook is the gate, so a merge that passes it does not prompt. The night settings file (HA-020) no longer repeats it as `deny`.
- **The merge command:** `gh pr merge <n> --squash --delete-branch --match-head-commit <sha> --body "Merge-gate: pass <sha>"`.
  - `--match-head-commit`: GitHub refuses the merge if a commit landed after the gate ran.
  - Squash: one commit on `develop` per PR, as today, so a revert is one commit.
  - `--delete-branch` deletes only the PR's head branch, remote and local. Condition 2 means it is never `develop` or `main`.
  - The `Merge-gate:` trailer marks an agent merge in `develop`'s history (Decision 8).
- The rule files change through [RP-031](../architecture/rule-proposals.md), accepted with this ADR and applied in a maintenance run (ADR-0012). Until then nothing changes: the `ask` rule and the global hook still stop every merge.

### 4. Evidence: one PR comment before the merge (PO: "return an evidence that it works as intended and covers the plan / ticket")
After the gate prints `merge` and before `gh pr merge`, `product-owner` posts one comment, "merge evidence" (shape in `.claude/rules/github-writing.md`, RP-031):
- per `AC-n`: MET, and the check that proved it (the row in `feature-map.md`, with the verifier's or tester's stamp);
- per plan task: its commits;
- the tester's result, or "e2e not configured";
- the `./scripts/check` result on the head (the CI check and its short output);
- the gate's output, verbatim, in Agent context;
- a link to the `check-before-main` issue, when there is one (Decision 5).

The comment is the record. Conditions 4, 10 and 16 are what enforce it.

### 5. "Needs human eyes" does not block (PO answer 3)
- When "Needs human eyes" lists anything, `product-owner` opens one issue before the merge, labelled `check-before-main` plus the PR's `area:` labels. Its "Done when" has one checkbox per step, written so a non-developer can follow it. The evidence comment links it. The PO checks the steps and closes the issue before promoting `develop` to `main`; a problem becomes a bug issue (bug flow).
- **Why a dedicated label, not `needs-po-decision`:**
  - `needs-po-decision` marks a product question with options. It takes its default after `sla_hours` (ADR-0004), and the gate's condition 12 refuses a merge while one is open.
  - A list of things to look at has no options and no default, and must not block code or merges.
  - A separate label gives the PO one query before each promotion: `gh issue list --label check-before-main --state open`.
- ADR-0017 Q-021 A ("the PO checks it before the merge") becomes "before `develop` is promoted to `main`".

### 6. Ticket status (PO: "update ticket status")
- **The issue closes by itself.** GitHub closes the issue named by `Closes #N` when a PR is merged into the default branch: "When you merge a linked pull request into the default branch of a repository, its linked issue is automatically closed" (GitHub docs). `develop` is the default branch (ADR-0020 Decision 3, amended). Experiment E5 confirms this on the first agent merge.
- **The board item moves to `Done`** through the board's own automation ("item closed / PR merged → Done", HA-012). If it is not in `Done` after the merge, `product-owner` moves it with `gh project item-edit`.
- **A status-update comment on the issue** (`github-writing.md` shape): `done`, the squash commit, a link to the evidence. Next: it reaches `main` when the PO promotes `develop`; plus the `check-before-main` link, if any.

### 7. Rollback
- A bad merge is undone with `git revert` of the squash commit on a `fix/` branch, as a normal PR through the bug flow and the same gate. Never a force push, and never a direct push to `develop`.
- A red check on `develop` after an agent merge (CI also runs on pushes to `develop`, HA-025) starts the revert at once. A revert for any other reason is the PO's call.

### 8. Metric
- `./scripts/scoreboard` gains one line, read from `develop`'s first-parent history: `merges: <n> by agents, <m> by the PO; reverted agent merges: <k>`. A commit with the `Merge-gate:` trailer is an agent merge. A revert names its commit in "This reverts commit <sha>". The line needs no network and no new `run.md` field.
- On the MacBook, agents act as the PO's account, so GitHub cannot tell who merged. The trailer and the evidence comment can.
- `docs/goal.md` gains K7: reverted agent merges, target 0. The share of agent merges is reported, with no threshold yet.

### 9. Before the first agent merge
- [ ] RP-031 applied in a maintenance run, with the scripts of its Target 1 built and tested before it, and experiments E1 to E6 run.
- [ ] HA-023: the PO's global rule and hook let this repo's gated merge through.
- [ ] HA-025: a CI workflow runs `./scripts/check` and `./scripts/tests/run.sh` on PRs into `develop` and on pushes to `develop`. Without a CI check, condition 10 refuses every merge.
- [ ] HA-024 (GitHub enforces the CI check and blocks force push and deletion on `develop`) needs GitHub Pro. Day merges start before it: [Q-041](../architecture/questions.md) A (PO, 2026-11-17). Optional, for nights too ([Q-043](../architecture/questions.md), PO, 2026-11-17).
- A real `./scripts/check` is not a precondition. Condition 15 already limits agent merges to branches that change no code until a stack exists.

## Rejected alternatives
- **Keep the PO as the merge button** (ADR-0007 C as written). The PO is the bottleneck, and since Q-040 the production gate is the promotion to `main`.
- **GitHub auto-merge (`gh pr merge --auto`) with required checks.** On GitHub Free it is not enforced on a private repo. It also knows only GitHub's checks, not the verdicts, stop list, protected paths or questions, which are local. Revisit once the server enforces rules: the gate could then report itself as a required status check.
- **The model judges the merge**, for example the reviewer reading the PR. A merge cannot be undone from inside the pipeline, and a judgement cannot be tested. The source moved this into code for the same reason.
- **A `verdict merge` subcommand.** It would bring network calls into an offline tool (Decision 3).
- **A merge commit or a rebase merge.** Squash keeps one commit per PR on `develop`, as today, and a revert is one commit. The PO's promotion to `main` keeps its merge commit (ADR-0020).
- **"Needs human eyes" blocks the merge.** The PO chose no (answer 3).
- **The follow-up issue as `needs-po-decision`.** It would take a default after 48 hours and block merges (Decision 5).
- **Operator consent to merge without CI**, as in the source. No CI means no agent merge.

## Consequences
- **ADR-0007 Decision 4:** two items leave "Still behind a gate", but only for a feature PR into `develop` that passes this gate: `gh pr merge`, and deleting that PR's own head branch. These stay with the PO: a push to `main` or `develop`, a force push, deleting any other branch, deleting the repo, and any merge into `main`. Rejected alternative C no longer holds for `develop`. A pointer line in ADR-0007 names this ADR.
- **ADR-0017:** the chain ends "PR ready → merge gate → an agent merges into `develop`, or the PO when the gate leaves it to them". Q-021 A: `human` rows are checked before the promotion to `main`. A pointer line in ADR-0017 names this ADR.
- **ADR-0020:** a pointer line in ADR-0020 names this ADR.
  - Decision 1: a night step may merge into `develop`, through this gate only.
  - Decision 5: "merge" there now means a merge into `main`, or one outside this gate.
  - Decision 7: "Nothing merges" becomes "merges into `develop` only through this gate".
  - Decision 9: the night report lists the PRs agents merged, then the PRs that wait for the PO, in merge order. The merge order now concerns only the latter, and condition 13 keeps `**Blocked by:**` in force for agent merges.
  - Decision 6b: a ruleset on `develop` must not require an approval, because a bot cannot approve its own PR. It requires status checks only. `main` keeps its approval (HA-013).
  - Stacked PRs: an agent merges a stacked PR only after GitHub retargets it to `develop`, which happens when the lower PR's branch is deleted by its merge (experiment E4). Until then, condition 1 refuses it.
  - HA-020: the night settings file repeats 6 `ask` rules as `deny`, not 7; `gh pr merge` is judged by the hook.
- **`docs/goal.md`** changes in the same commit: the chain, the night-mode bullet, K1, K5, a new K7, and the non-goal "Merge, push to `main` or force push without a human". It is not a protected or rule file.
- **Docs that are not rule files**, changed with RP-031 so they never describe a gate that is not live yet: `MANUAL.md` step 5, the `README.md` chain line, and the header comment of `.github/workflows/retro.yml`. That last one is a protected path, so the PO marks that PR ready. The retro still runs on every merged PR whoever merged it: its trigger is `pull_request: closed` with `merged == true`.
- **K1 in the day** drops by one prompt per merged PR. **K2** is unchanged: a merge was a PO decision and is not counted. **K5** becomes "no merge into `main`, no merge outside the gate, no push to `develop` or `main` by an agent".
- **A gap for the PO:** `.github/CODEOWNERS` names the PO as owner of `docs/adr/`, `docs/goal.md`, `docs/architecture/questions.md` and `intent/`. None of them is a protected path, and a branch that changes only documents is "ready (no code changed)" without a checker (RP-013). So agents could merge an ADR or a goal change that nobody read. Closed by [Q-042](../architecture/questions.md) A (PO, 2026-11-17): `docs/adr/**` and `docs/goal.md` are protected paths.
- **Cost:** one CI run per push, and one more trunk merge and CI run when `develop` moved (condition 14).
- **Risk until HA-024:** the gate is local. A bypassed or mis-parsed hook could merge a PR with red CI into `develop`. It cannot reach `main`. A revert is one PR (Decision 7).

## Experiments (technical; settled by running them, before RP-031 is applied)
- **E1:** with `Bash(gh pr merge *)` in `allow`, does a `PreToolUse` hook that exits 2 still block the call, in auto mode too?
  - **Result (2026-11-17): yes.** In an auto-mode session, `gh pr comment 99999 --body markPullRequestReadyForReview` matches the `allow` rule `Bash(gh pr comment *)`; `ready-gate.sh` exited 2 and the call never ran ("BLOCKED: mark a PR ready with `gh pr ready <number>` …").
- **E2:** `gh pr merge --delete-branch` run where the head branch exists locally or is checked out in a worktree. Do the merge and the remote deletion still succeed, and what happens to the local branch and the checkout?
  - **Result, branch checked out in the main checkout (2026-11-17, #49 merged by the PO):** the merge and the remote deletion succeeded. `gh` switched the checkout to `develop`, fast-forwarded it to the squash commit and deleted the local head branch.
  - **Result, branch checked out in another worktree (2026-11-17, #50 merged by the PO):** the merge and the remote deletion succeeded, but `gh` printed `failed to delete local branch …: cannot delete branch … used by worktree at …` on stderr. The PR was `MERGED`. So an error after the merge command does not mean the merge failed: the agent reads `gh pr view <n> --json state` before it starts the merge step again, and removes the branch's worktree before it merges (RP-032).
- **E3:** on this repo, with no rule enforced, what `mergeStateStatus` does GitHub give when CI is pending, failing or absent? Is `CLEAN` ever given with a failing check? Condition 10 covers each case either way; this tells whether condition 9 adds anything.
  - **Result (2026-11-17, on #49):** no CI check yet → `CLEAN`; `check` in progress → `UNSTABLE`; a failing commit status → `UNSTABLE`; all green → `CLEAN`. `CLEAN` was never given with a failing or pending check, but it is given with no check at all, so condition 10 is the one that refuses a commit without CI; condition 9 is a second guard. A draft PR reports `CLEAN`, not `DRAFT`, so condition 3 is needed.
- **E4:** when a lower PR merges with `--delete-branch`, does GitHub retarget the PR stacked on it to `develop`?
  - **Result (2026-11-17): yes.** #50 was retargeted from #49's branch to `develop` when #49 merged. No CI run starts on a retarget (`pull_request` runs on opened, synchronize and reopened), so a retargeted PR has no check until its next push. Condition 14 forces that push anyway: `develop` holds the squash commit, not the lower PR's commits, so the branch merges `develop` (`git-flow: sync`) and the push runs CI.
- **E5:** does `Closes #N` close the issue on a squash merge into `develop`, and does the board item move to `Done` (HA-012)?
  - **Result (2026-11-17): yes, both.** #48 closed as completed when #49 merged, and its board item moved from `Review` to `Done` by itself.
- **E6:** does `statusCheckRollup` list both Actions check runs and commit statuses, and does a queued run show as pending?
  - **Result (2026-11-17):** it lists both, as `CheckRun` (`status`, `conclusion`) and `StatusContext` (`state`); the gate read a failing `StatusContext` as `FAIL ci`. The run was `IN_PROGRESS` by the first read, so `QUEUED` was not seen; the gate counts every `CheckRun` that is not `COMPLETED` as pending, so a queued run cannot pass either way.
