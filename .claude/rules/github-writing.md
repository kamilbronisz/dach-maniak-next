# GitHub writing format (ADR-0007)

GitHub (issues, PRs, comments, board) is the source of truth for work and changes. Every write must make the change easy to find. This file is the only definition of the format; skills and agents point here.

## Shape of every PR, issue and comment

1. **Human section first, expanded.** Plain language: what changed and why, and how to check it. No jargon, no file lists.
2. **Agent context, collapsed:**

```markdown
<details><summary>Agent context</summary>

- Files/areas: <paths or areas touched>
- Chain: intent/<slug>.md · specs/<slug>/spec.md · specs/<slug>/plan.md · AC-1, AC-2
- `./scripts/check`: <pass | fail | fail (pre-existing at baseline)>, <short real output>. Write `fail (pre-existing at baseline)` only when `./scripts/check-baseline` printed `fail pre-existing`.
- Decisions: <choices made, ADR/Q-NNN links>
- Follow-ups: <#issue or "none">

</details>
```

## Conventions

- Label every issue and PR `area:<x>` (the part of the product it touches, e.g. `area:auth`).
- A PR names its issue with `Closes #N` in the human section.
- A PR targets trunk (`develop`): `gh pr create --draft --base develop`. Never `main`.
- Label `check-before-main`: an issue of steps the PO checks before promoting `develop` to `main` (ADR-0021). It is not a question: it never takes a default and blocks nothing.
- Branch: [Conventional Branch 1.1.0](https://conventionalbranch.org/), `<type>/<issue>-<slug>`, e.g. `fix/42-login-timeout`. Drop `<issue>-` only when there is no issue.
  - `<type>`: `feat` (new behaviour), `fix` (bug), `hotfix` (urgent fix for production), `release` (e.g. `release/v1.2.0`), `chore` (tooling, docs, deps, factory rules). `feature` and `bugfix` are accepted aliases; prefer the short form. Agent types (`claude/`, `ai/`, ...) are not used.
  - `<slug>`: lowercase `a-z`, `0-9` and single `-` between words; `.` only between letters or digits (versions). No spaces, underscores, `--`, or `-`/`.` at the start or end. Matches `specs/<slug>/` when there is a spec.
  - Trunk (`develop`, origin's default branch) has no prefix. `main` is the PO's release branch and no agent pushes to it. The push-guard hook enforces this format.
- `**Blocked by:**` is followed only by one `- #N — <why>` line per blocker, or the single line `- None.`, then a blank line. Nothing else goes in that list; agents parse it. In issues filed through the form, the `### Blocked by` heading is the same field.

## PR body

```markdown
Closes #N

**What changed:** <1-3 sentences, plain language>
**Why:** <the problem or goal>
**How to verify:** <steps a non-developer can follow>

**Affected areas** (scope for QA)
| Area | Screens / flows | Why affected | Kind |
|------|-----------------|--------------|------|
| area:<x> | <screens> | <what changed> | direct \| indirect |

**Verified automatically:** <AC-n: one plain line each, with the check that proved it>
**Needs human eyes:** <`human` rows and open tester findings as numbered steps a non-developer can follow; known issues, or "none". When an agent merges the PR, these steps go into a `check-before-main` issue>

<details><summary>Agent context</summary> … </details>
```

- The PR opens as a **draft** right after the build and is marked ready when the `tester` returns `passed` (or after the verifier when `./scripts/e2e` is not configured) and `./scripts/verdict ready` prints `ready`: a verdict given to an older diff does not count. The PR body is the only home of Affected areas (ADR-0017). An agent then merges it into `develop` once `./scripts/merge-gate` prints `merge`, right after posting the merge evidence comment (ADR-0021).
- Affected areas: `coder` writes them (direct = screens using files it changed; indirect = shared screens, data or components that use them), `verifier` corrects them, `product-owner` applies the corrections with `gh pr edit`. "Verified automatically" and "Needs human eyes" are filled when the PR is marked ready.

## Issue body: task

```markdown
**Goal:** <what should be true when done, and why>
**Done when:**
- [ ] <checkable outcome>
**Blocked by:**
- #N — <why it must close first>

<details><summary>Agent context</summary> … </details>
```

## Issue body: bug

```markdown
**What happens:** <observed behaviour>
**What should happen:** <expected behaviour>
**Steps to reproduce:**
1. …

<details><summary>Agent context</summary> … (suspected area, failing test once written) </details>
```

## Issue body: check before main

Title: `Check before main: #<PR> <PR title>`. Labels: `check-before-main` and the PR's `area:` labels.

```markdown
**Goal:** before `develop` is promoted to `main`, check what agents could not check in #<PR> (merged into `develop`).
**Done when:**
- [ ] <each "Needs human eyes" step, as a step a non-developer can follow>
**Blocked by:**
- None.

<details><summary>Agent context</summary> … (PR, squash commit, the `human` rows and tester findings these come from) </details>
```

## Comment: status update

```markdown
**Status:** <in progress | blocked | ready for review | done>, <one sentence>
**Next:** <what happens next, and who>

<details><summary>Agent context</summary> … </details>
```

## Comment: review reply

```markdown
<Fixed in <sha>: what changed | Declined: why | Answer: …>

<details><summary>Agent context</summary> … </details>
```

## Comment: merge evidence

Posted on the PR by `product-owner` after `./scripts/merge-gate` printed `merge`, right before the merge (ADR-0021).

```markdown
**Merging into `develop`:** <one sentence: what this PR delivers>. Every acceptance criterion is met and every plan task is done; issue #N closes with this merge.
**Left for the PO before `main`:** <#issue (check-before-main) | none>

| AC | Met | Proved by |
|----|-----|-----------|
| AC-1 | MET | <the check from feature-map.md, e.g. e2e test `<slug>:AC-1`, `./scripts/check`, code read> |

| Plan task | Commits |
|-----------|---------|
| T1 | <sha>, <sha> |

**App tests:** <tester passed: n tests in area:<x> | e2e not configured>
**`./scripts/check` on <head sha>:** <pass, CI check `<name>`, short real output>

<details><summary>Agent context</summary>

- Merge gate (`./scripts/merge-gate <n> --sha <head sha>`), verbatim:
  <its output, every line>
- Chain: intent/<slug>.md · specs/<slug>/spec.md · specs/<slug>/plan.md · specs/<slug>/feature-map.md
- Follow-ups: <#issue or "none">

</details>
```

Commit messages: a plain-language subject line, then `Refs #N`.
