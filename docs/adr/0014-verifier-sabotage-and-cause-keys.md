---
status: accepted
date: 2026-11-04
decision_makers: [Project Owner]
consulted: [architect]
source: Q-012, Q-013 (PO: „implement next-steps”, 2026-11-04, in a maintenance run), https://github.com/pullboard-dev/pullboard (MIT, `docs/sources.md`), issues #2, #3
supersedes: []
---
# 0014. The verifier breaks the code under every AC, rejections carry a cause key

## Context
The `verifier` ran the check from `plan.md` and recorded the result, so a green test gave `MET` regardless of the code. The retro in `product-owner.md` was meant to react to "the same mistake twice", but nothing said when two mistakes are the same. Pullboard breaks every change, rejects with a fixed code and counts repeats by cause key.

## Decision
- Q-012 B: for every AC row with a runnable check, the `verifier` breaks or reverts the code that the check covers in an ephemeral worktree, keeps the test, runs the check and confirms it is red. A check that stays green gives `NOT MET` with the reason `INSUFFICIENT_EVIDENCE`.
- At least one edge case per AC when the input allows it (empty, zero, one, limit, first/last).
- Every `failed`/`blocked` return has one code: `TEST_FAILURE | BEHAVIOR_MISMATCH | INSUFFICIENT_EVIDENCE | STALE_HEAD | OTHER`.
- Q-013 B: every reviewer `must_fix` and every verifier `NOT MET`/`CANNOT VERIFY` row has `cause: <kind>:<key>` (`test:<file>::<name>`, `ac:<AC-n>`, `rule:<pass from REVIEW.md or rule file>`, `plan:<task>`, `other:<slug>`). The format has one home: `REVIEW.md`.
- `product-owner` copies the keys to `## Deviations and corrections` in `run.md`. When a key appears twice, the retro proposes a fix through `/po-question` (ADR-0012).

## Rejected alternatives
- A) No change. Tests that prove nothing pass as `MET`, and "twice" stays a judgement by eye.
- Q-012 C) Breaking only, with no edge cases and no codes. The codes feed the cause keys.
- Q-013 C) The factory drafts the rule and the check itself before asking the PO. No evidence that we need this.

## Consequences
- One extra check run per AC.
- The `verifier` now writes in its ephemeral worktree (never committed) for the breaking step. It still does not edit code on the PR branch.
- Changes in `verifier.md`, `reviewer.md`, `product-owner.md` and `REVIEW.md` go through a maintenance run (ADR-0012).
