---
status: withdrawn
date: 2026-11-26
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: PO in chat 2026-11-26 ("go with suggested", on the phased adoption of Claude Ship); `docs/sources.md` §3, the "Claude Ship" row (article of 2026-11-23); https://code.claude.com/docs/en/code-review, https://code.claude.com/docs/en/code-review-setup, https://code.claude.com/docs/en/code-review-pull-requests, https://code.claude.com/docs/en/code-review-costs (all read 2026-11-26); HA-028; RP-033; Q-044 (open)
supersedes: []
---
# 0022. Claude Code Review: a three-PR trial next to the `reviewer`; PR Steward only after a later ADR

## Context
**Withdrawn 2026-12-05 (PO in chat):** "We don't use Claude code review for now. We only use our internal reviewer skill / agent". Nothing below is in force: the `reviewer` agent stays the only reviewer, no trial runs, and RP-033, HA-028 and Q-044 are closed with it. A later ADR is needed to bring Code Review back.

The PO, on 2026-11-26, verbatim: "go with suggested". What was suggested, and so accepted, is the phased adoption of Claude Ship written below.

Claude Ship is Anthropic's PR system on GitHub, for Team and Enterprise plans only (facts in the `docs/sources.md` row). It has three parts:
- **Code Review** (generally available): several agents on Anthropic's servers review a PR, verify their findings, post inline comments, a summary, and a check run named `Claude Code Review`. The check run concludes `neutral` (or `skipped` after a push that keeps an earlier result), never as a failure. A review reads the diff and the code around it and never runs code. Inside a review its access to the repo is read-only, and it pushes nothing.
- **PR Steward** (beta): pushes commits to keep a PR green (failing checks, conflicts, review comments).
- **Claude Approvals** (beta): a policy file that approves routine PRs or asks a human. It can be a required check.

What the docs say that matters here (read 2026-11-26):
- **Trigger.** Each repo has a "Review runs" setting: once after PR creation, after every push (the default for a newly added repo), or Manual (`@claude review`). Automatic reviews skip drafts. A top-level PR comment that starts with `@claude review` runs one review, on a draft too. It must come from a person with write access; comments from bots start nothing. `@claude review always` subscribes the PR to a review on every later push.
- **Instructions.** A review follows `REVIEW.md` and `CLAUDE.md` from the base or default branch, never from the PR's own changes.
- **Cost.** It is billed on tokens through usage credits, apart from the plan's included usage, and billed to the Claude organization. The docs give no flat price. Anthropic's launch figure (March 2026, quoted by third-party articles read 2026-11-26) was an average of 15 to 25 USD per review, rising with PR size. An Owner sets a monthly limit for the "Claude Code Review" service at claude.ai/admin-settings/usage. When the limit or the credits run out, reviews are skipped and a comment on the PR says why. Only an Owner sees the cost per review, on the Claude Ship admin page and in the analytics.
- **Setup.** An Owner of the Claude organization turns it on in Organization settings > Claude Ship. The Claude GitHub App must reach the repo. The setup dialog offers Steward next to Code Review, and Steward must be cleared there. The docs name a GitHub organization owner for the App install, and they exclude personal accounts only when a whole organization is covered. Our repo belongs to a personal account, so whether it can be added is checked in HA-028.
- **A clash with this repo.** `.github/workflows/claude.yml` runs the Claude Code GitHub Action on any comment by the owner that contains `@claude`. The docs warn that an `@claude review` comment then starts the Action as well. That workflow has `contents: write`, so it could push to the PR branch.

What stands here:
- The `reviewer` reviews every diff against `REVIEW.md`, `spec.md` and `plan.md`. The verifier and the tester judge the same diff, and a verdict counts only for the diff it judged (RP-013, `./scripts/verdict`). The merge gate (ADR-0021) refuses an agent merge on a pending check (condition 10) and on any unresolved review thread (condition 11).
- `./scripts/gh-text` keeps only what trusted accounts wrote (RP-019). The Claude App's comments are left out.
- `task_cost_limit_usd` is 20 USD per task (ADR-0008).

## Decision

### 1. Phase 1: a trial of Code Review only
- Turn on **Code Review** for this repository only, with "Review runs" set to **Manual (`@claude review`)** and the **Standard** level (HA-028). Steward stays cleared, and no Approvals policy file is added.
- **Our pipeline does not change.** Code Review is an extra input and decides nothing:
  - its findings never enter `review.md`, a `must_fix` list or a coder brief;
  - its check never fails;
  - no verdict, gate or merge waits on its findings.
- **If the PO's plan is neither Team nor Enterprise, the trial is cancelled.** Phase 1 does not run, nothing in this repo changes, RP-033 is withdrawn and the `docs/sources.md` row becomes Skip, with "plan" as the reason. Buying a plan for it is the PO's call, not part of this ADR. The same holds if HA-028 finds that this repo cannot be added.

### 2. Trial protocol
- **Which PRs:** the first 3 PRs into `develop` opened after HA-028 and RP-033 are done whose diff changes a file outside `docs/`, `intent/`, `specs/` and other `*.md` files. Code Review looks for correctness bugs, so a docs-only diff tells us nothing. In this repo such a PR changes a protected path (`scripts/**`, `.claude/**`, `.github/**`, `factory/**`), so the PO marks it ready and merges it anyway. Once the factory runs a product, product PRs count too. Day sessions only.
- **Who comments, and when:** `product-owner`, as the account the agents use (on the MacBook, the PO's own account, so the comment is not a bot's). It posts one top-level comment, `@claude review`, on the **draft** PR when it dispatches the round-1 `reviewer`, so both judge the same head commit.
  - Never `@claude review always`.
  - A second request is allowed only if the first check run failed or timed out.
  - No push to the branch (not `review.md`, not a fix) until the `Claude Code Review` check run on that head has completed, or 60 minutes have passed. In that case the trial note says `timed out`, and the work goes on.
  - The reviewer never sees Ship's findings, so its findings stay its own.
- **The comparison, per PR:**
  1. `./scripts/gh-text review <n>` (RP-033) writes the check run's findings table, quoted, to `.factory/inbox/`. The `reader` reads it first (RP-019).
  2. A fresh `reviewer`, not the one of that round, gets both finding lists and the diff at that head. It only classifies each finding: `both` (the same issue at the same place), `ship only` or `ours only`; then `real` or `false positive`, with `file:line` evidence.
  3. `product-owner` writes the result to the trial note.
- **Where it is recorded:** one file, `docs/research/<date of the first trial PR>-claude-code-review-trial.md`, one section per PR:
  - PR, head sha;
  - our round-1 verdict and findings (from `review.md`);
  - Ship's findings with their severity (Important, Nit, Pre-existing);
  - the classification table and its counts: found by both, Ship only, ours only, false positives on each side;
  - **time:** our reviewer dispatch from start to return; Ship's check run from `started_at` to `completed_at`;
  - **cost:** our reviewer dispatch's cost as the session reports it; Ship's cost per review, which only an Owner can read (Claude Ship page, the repo row, Edit, Cost), so the PO adds it.
  - At the end, the architect writes a summary and a verdict proposal, and the PO decides through `/po-question`.
- **A real Ship-only finding:** a P1 or P2 that Ship found and our reviewer missed, judged real, goes into the PR's "Needs human eyes" and into a bug issue (`.claude/rules/github-writing.md`). It does not enter the fix loop, so the pipeline stays unchanged, and the finding is not lost.
- **Exit criteria, after the third PR.** These thresholds are agent proposals; the PO can change them when deciding.
  - **Keep** (a later ADR and RP make the `@claude review` step permanent): across the 3 PRs, Ship found at least one real P1 or P2 that our reviewer missed, its false positives are fewer than its real findings, and no review cost more than `task_cost_limit_usd`.
  - **Drop** (Code Review off, sources row Skip, RP-033's trial step removed): no real Ship-only finding, or more false positives than real findings, or a single review over `task_cost_limit_usd`.
  - **Phase 2** is considered only after a Keep, and only through the ADR of Decision 3. A Keep alone does not start it.
  - The trial also ends early, as Drop, if the spend limit skips a review twice in a row.

### 3. Phase 2: PR Steward, only after a later ADR
Steward stays off until an ADR decides at least these:
- **Verdicts.** Every Steward push changes the diff, so the verifier's and tester's verdicts (and the reviewer's, RP-013) become stale under `./scripts/verdict`. The ADR must say how such a push makes them run again: who notices it, and in which order.
- **Local hooks.** Steward pushes from Anthropic's servers, outside our hooks:
  - `needs-gate` (a plan task whose HA is open);
  - `push-guard` (branch names, protected branches);
  - the stall rule (`./scripts/verdict stall`);
  - protected paths (RP-020), because Steward could change `scripts/**` or `.claude/**` on a PR.
- **Night runs.** How Steward relates to night runs and the `night_stop` kinds (ADR-0020, RP-018).
- **Cost.** Its cost against `task_cost_limit_usd`.

### 4. Claude Approvals
- Out of scope until phase 2 is evaluated.
- If it is ever taken, it is at most an extra required check next to `./scripts/merge-gate`, never a replacement. Protected paths, `night_stop` and the PO's promotion to `main` stay as ADR-0021 has them.
- No policy file goes on `develop` during the trial: the docs say a policy file can start billed reviews that the Manual setting would not start.

### 5. Cost guard
- The monthly limit for the "Claude Code Review" service is set at claude.ai/admin-settings/usage, within `task_cost_limit_usd` (20 USD today; the PO's words). If the launch average still holds, 20 USD a month buys about one Standard review, so the trial would take about three months. [Q-044](../architecture/questions.md) asks whether to raise the limit for the trial month only. Until it is answered, the limit is 20 USD.
- Manual mode, this repo only, never whole-organization coverage, never `@claude review always`, at most one request per trial PR (two if the first failed). So no review starts by itself and none runs on each push.
- One review over `task_cost_limit_usd` ends the trial as Drop. That is ADR-0008's per-task limit applied to a single review.
- Ship's cost is billed to the Claude organization, apart from the session costs in `run.md`. It is recorded in the trial note, not in `cost_usd`.

### 6. `REVIEW.md` comes from the base branch
Code Review reads `REVIEW.md` and `CLAUDE.md` from `develop` (the default branch), never from the PR. So:
- a PR that changes `REVIEW.md` is judged by Ship under the old version, the same rule RP-020 sets for our own checks;
- during the trial Ship and our reviewer follow the same `REVIEW.md`, with no Ship-only section, so the comparison is fair. `REVIEW.md` names `spec.md` and `plan.md`. Ship may read them from the repo, but it does not get the verdicts or our run files.

## Rejected alternatives
- **Turn on all of Ship at once** (Code Review, Steward, Approvals). Steward's pushes would make our verdicts stale and slip past the local hooks before any rule handles it (Decision 3).
- **Review runs "Once after PR creation" or "After every push".** Our PRs open as drafts, which automatic reviews skip, so a review would start only when the PR is marked ready, after our checks, on a different diff than the reviewer's. "After every push" would also multiply the cost.
- **Give Ship's findings to the reviewer or the coder.** The trial could then not tell who found what, and the PO said Code Review decides nothing.
- **Replace the `reviewer` with Code Review.** It cannot check ACs against `spec.md` or run anything, and it costs more per review than a reviewer dispatch. The trial measures whether it adds anything first.
- **Let the PO post every `@claude review` by hand.** It works, but it puts the PO back in the loop on every trial PR. RP-033 has `product-owner` do it.

## Consequences
- **Preconditions before the first trial PR:**
  - HA-028 is done;
  - RP-033 is applied in a maintenance run (ADR-0012);
  - RP-033 Target 1 is merged, so an `@claude review` comment no longer starts `.github/workflows/claude.yml`. `.github/**` is a protected path, so the PO merges that PR.
- **Merge gate (ADR-0021):**
  - While Ship's check run is queued or in progress, condition 10 counts it as pending and refuses an agent merge. Once it concludes `neutral` or `skipped`, it passes.
  - Ship's inline comments open review threads, so condition 11 refuses an agent merge until they are resolved. The trial PRs are ones the PO merges, so this costs nothing in practice. If a trial PR could otherwise be merged by an agent, it waits for the PO, who resolves the threads; agents do not resolve Ship's threads.
  - Outside the trial nobody comments `@claude review`, so no thread and no check run appear.
  - Whether a failed or timed-out review ever concludes other than `neutral` or `skipped` is not in the docs; the trial records it.
- **Reading Ship's output:** `./scripts/gh-text` leaves out the Claude App's comments, as RP-019 wants. RP-033 adds one mode that reads the check run's findings table as quoted data for the `reader`. Nothing reads Ship's inline comments.
- **Wait per trial PR:** pushes to a trial PR wait up to 60 minutes for Ship's check run (Decision 2). There is no wait outside the trial.
- **The Claude GitHub App** holds broader permissions than a review uses, and they are shared with other Claude features (the docs). Code Review itself reads only. Steward would use the write permissions, which is one more reason for Decision 3.
- **HA-019 (the agents' own GitHub account on the VPS):** whether a comment from that machine account starts a review is not tested. The trial is day-only, on the MacBook.
- **`docs/sources.md`:** the Claude Ship row stays Proposed until the trial ends, and then becomes Adopt (Keep) or Skip (Drop).
