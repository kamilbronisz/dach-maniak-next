---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-001
supersedes: []
superseded_by: [0007 (partly: the channel for questions to the PO)]
---
# 0001. One decision register: questions.md → docs/adr (MR-ADR)

## Context
Research proposed a separate `decisions/DEC-NNNN` register, approved by merging a PR. The repo is not on GitHub yet.

## Decision
- Questions to the PO go to `docs/architecture/questions.md`, and decisions go to `docs/adr/NNNN-*.md`.
- This is one register for product, process and architecture decisions.
- An ADR has a header with MR-ADR fields (SFF-RFC-0005, draft): `status`, `decision_makers`, `consulted`, `rejected_alternatives`, `supersedes`.
- Once we move to GitHub, approval is the merge of the PR with the ADR (CODEOWNERS = PO).

## Rejected alternatives
- A) The current simple format without MR-ADR fields. It matches softwarefactory.org less well.
- B) A separate `decisions/` directory. It means two registers and does not work without GitHub.

## Consequences
- Works from today, without git and GitHub.
- If the RFC changes the MR-ADR format, we record it in a new ADR.
