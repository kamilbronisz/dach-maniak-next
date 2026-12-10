---
name: git-flow
description: Shared git procedures (get onto the right branch, sync with trunk, resolve conflicts, salvage a dead agent's work, one worktree per parallel coder). Other skills and agents reference them by name, e.g. "git-flow: sync", instead of restating them.
---

# git-flow

Procedures only. Workflows reference them as "git-flow: <procedure>".

**Trunk:** `git symbolic-ref --short refs/remotes/origin/HEAD` with the `origin/` prefix stripped. If that fails (no remote yet), use `develop`.
**Branches:** named as in `.claude/rules/github-writing.md` (Conventional Branch), e.g. `feat/42-login-timeout`.

**Push to `develop` or `main`, force push, any merge into `main` and remote branch deletion need the Project Owner's explicit confirmation, every time.** A merge into `develop` goes only through `product-owner`'s merge step; its `--delete-branch` removes the merged PR's own branch and nothing else (ADR-0021). Pushing a named feature branch is automatic (ADR-0007). The push-guard hook, the merge-gate hook and the `ask` rules in `.claude/settings.json` enforce this. Never try to get around them.

## ensure-on-branch

1. Pick the target: a new branch named as in `github-writing.md`, cut from trunk, or the existing branch the task continues.
2. Already on it: no switch. Pull the latest commits if the branch tracks a remote, and send any conflict to `## conflicts`.
3. Otherwise check the tree: `git status --porcelain`. If it is dirty, STOP and ask whether to commit, stash or abort. Never switch branches over uncommitted changes.
4. Once the tree is clean: `git fetch origin` (skip it if there is no remote), then `git switch -c <name> origin/<trunk>` (new branch, or `<trunk>` when there is no remote) or `git switch <name>` (existing branch).
5. Never commit directly on trunk.

## sync

Bring a branch up to date with trunk without rewriting history someone else depends on.

1. Shared branch (it has been pushed or backs an open PR) → `git fetch origin && git merge origin/<trunk>`.
2. Local-only branch, never pushed → `git fetch origin && git rebase origin/<trunk>` is allowed.
3. Unsure → treat it as shared and merge.
4. Conflicts → `## conflicts`.

## conflicts

1. Let git report the conflicts from the merge or rebase.
2. **Trivial** (whitespace, import order, a lockfile, non-overlapping edits): resolve them and show the resolution in your report.
3. **Semantic** (overlapping logic, unclear intent): STOP. Show both sides and do not guess. If choosing a side is a product call (see `product_calls` in `factory/project-owner.yaml`), raise it with `/po-question`. Otherwise report it to the orchestrator.
4. After resolving, read `git diff`, run `./scripts/check`, then continue the merge or rebase.

## recovery

Salvage work left by an interrupted or dead agent.

1. `git status`: see what is staged, unstaged and untracked.
2. `git diff` and `git diff --staged`: read what actually changed. Never trust the dead run's summary.
3. Run `./scripts/check`. Partly applied work can look done and still fail.
4. Stage only the files you confirmed are good, by path (`git add <path>`), never `git add -A` or `git add .`. Leave anything unclear for the orchestrator to inspect.

## worktree

One worktree per parallel `coder`, so parallel tasks do not touch each other's files.

Use the built-in mechanism only: agent frontmatter `isolation: worktree` (as in `coder.md`), or `claude --worktree <name>` for a whole session. Claude Code creates and cleans up the worktree; never run `git worktree add` by hand.

Gitignored files (dependencies, local env files) do not follow into a worktree. Prepare it through the stack adapter, and stop and ask if it needs secrets.
