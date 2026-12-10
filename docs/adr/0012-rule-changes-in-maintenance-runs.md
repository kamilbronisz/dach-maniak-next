---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect]
source: Q-011 (PO: recommended, 2026-10-27), docs/research/2026-10-27-plugins-and-teachers-web.md (`protect-ai-infra.sh`, `self-improvement`)
supersedes: []
---
# 0012. Agent rules change only in a maintenance run

## Context
In teachers-web, an agent "writing down a lesson" during a task broke the rules. So a hook there blocks such edits, and changes go through a separate maintenance run. Here, CLAUDE.md said "mistake ×2 → add a correction", with no approval.

## Decision
- During a task, an agent does not edit `.claude/**`, `CLAUDE.md` or `REVIEW.md`. It proposes the change as a question to the PO (`/po-question`; once the board exists, an issue `needs-po-decision`, ADR-0007).
- A separate maintenance run makes the accepted rule changes: a human creates the `.claude/.maintenance` marker (gitignored), the session makes the changes, the human removes the marker.
- The `protect-infra` hook blocks edits to these paths when the marker is absent.
- Change 2026-11-04 (PO): the marker counts only for 2 hours after the last `touch`. The human no longer removes it; the run closes itself. A permanent marker was rejected because it would switch the hook off for good.

## Rejected alternatives
- A) Every rule change as a question, with no hook. Enforced by text only.
- C) The agent writes it itself, and the PO sees it in the PR. The check comes only after the fact.

## Consequences
- The hook, its tests, its registration in settings and the `.gitignore` entry go through the human (`human-actions.md`, HA-011).
- Agents can't create the marker themselves, otherwise the hook is empty. The hook also blocks a Bash command that creates it.
- The retro step in `product-owner.md` ends with a question to the PO, not a rule edit.
