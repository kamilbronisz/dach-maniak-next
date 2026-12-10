---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-002
supersedes: []
superseded_by: [0007 (partly: confirmation of every push)]
---
# 0002. GitHub as the factory platform

## Decision
- Repo, PRs, Issues and one GitHub Projects board.
- Status columns on the board: Inbox / Needs PO / Ready / In progress / Review / Done. Plus the label `needs-po-decision`.
- Agents work with GitHub through `gh`.
- Until the repo exists, `docs/status.md` is the temporary board.

## Rejected alternatives
- B) Linear for tasks. It means an extra tool and integration.
- C) Files only. It gives no control from a phone and no approval by merge.

## Consequences
- Control from a phone through GitHub Mobile and `@claude` comments.
- Creating the repo and the board, and every push, need PO confirmation.
