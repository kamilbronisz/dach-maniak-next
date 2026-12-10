---
status: accepted
date: 2026-12-05
decision_makers: [Project Owner]
consulted: [product-owner]
source: PO in chat 2026-12-05 (below); RP-034; Q-045 (A, PO in chat 2026-12-05: "go")
supersedes: []
---
# 0023. A Simplify step in every maintenance run cuts rules that cost more than they catch

## Context
The PO, on 2026-12-05, verbatim: "As part of this maintenance run I want another reduce-overengineering step that is able to take lessons from our runs and it can collect them. It can update our software factory config to be faster and reduce token spending."

Every rule source the factory has only adds: the Retro turns a repeated cause into a new check (`product-owner.md`, Retro), lessons add lines to briefs, and RPs add text. The only way out is the Effect step's revert, which needs three closed runs and fires only when a metric moves the wrong way. A rule that has no effect stays and keeps costing tokens every session. The rule files agents load are about 13,000 words today (`wc -w CLAUDE.md REVIEW.md .claude/agents/*.md`).

## Decision
1. The maintenance run (`MANUAL.md` §6) gets a **Simplify** step before it applies accepted entries. It reads only data that already exists: `./scripts/scoreboard`, the `Effect: no effect` entries in `rule-proposals.md`, the `overbuilt:` cause keys and the lessons of closed runs, and `wc -w` of the rule files.
2. Each cut is an ordinary `RP-NNN` whose **With** is shorter than its **Replace** (delete, merge, shorten, or a cheaper model tier). The PO accepts or rejects it through `/po-question` in the same run, and the run applies what is accepted. ADR-0012 stays whole: no rule changes without the PO.
3. At most 5 cuts per run, so the PO's review stays short.
4. Never cut a guard hook, a PO gate, a secrets or protected-path check, or a rule an ADR requires; that needs a new ADR first.
5. Runs record waste as `cause: overbuilt:<what>` (RP-034), so `./scripts/scoreboard --repeats` counts it like every other cause, with no new script.
6. The Retro's Effect step watches a cut like any other applied RP: if `rounds/AC` or `bugs/AC` rises after it, the revert is the next RP.

## Rejected alternatives
- A new `scripts/simplify` tool: everything it would count, the scoreboard already counts.
- Letting the maintenance session apply cuts without asking: breaks ADR-0012.
- A separate "simplifier" agent: one more role and more tokens, for a step the maintenance session can do.

## Consequences
- Until a run closes, only the `wc -w` and duplicate-fact part has data; the rest prints nothing.
- RP-034 changes `product-owner.md`, so it is applied in a maintenance run after the PO accepts it.
