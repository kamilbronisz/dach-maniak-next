---
name: summarize-changes
description: Use when asked to summarize what changed on a branch, or when another skill needs a PR-body-ready list of changes. Reads the actual diff and returns 4-8 bullets describing the final state.
---

# summarize-changes

Turns a diff into a short, accurate bullet list. It does not commit or open a PR.

When the bullets go into a PR body, follow `.claude/rules/github-writing.md`.

## Input

A range given by the caller. Default: everything on this branch that trunk lacks, committed or not. Trunk is resolved as in `git-flow`.

## Steps

1. `git diff --stat <trunk>...HEAD` and `git diff --stat HEAD` (uncommitted).
2. `git diff <trunk>...HEAD` and `git diff HEAD`: read the diffs.
3. `git ls-files --others --exclude-standard`: list untracked files, which the diffs above miss.
4. Write the bullets.

## Rules

- Read the diff first. Never summarize from memory or from the conversation.
- 4-8 bullets, one line each, no sub-bullets.
- Name what changed, not the file it is in.
- Only what is in the range. Nothing that was discussed but not done.
- No filler ("various improvements", "minor cleanup").
- Group related changes into one bullet. Skip obvious consequences such as moved imports.
- Describe the final state, not how you got there.
