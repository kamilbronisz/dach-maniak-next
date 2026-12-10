---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-005, PO decision of 2026-10-27
supersedes: []
---
# 0005. pstack as the execution base; MetaGPT only as a source of patterns

## Decision
- pstack (cursor/plugins) is declared in the project's `.claude/settings.json`.
- `/pstack:poteto-mode` is the default mode of the Build and Test stages.
- We do not copy pstack skills into the repo.
- The template's deterministic `ask`/`deny` rules and hooks take precedence over pstack autonomy. For example, every `git push` needs confirmation.
- From MetaGPT we take only patterns (roles, artifacts, SOPs), without the runtime.

## Rejected alternatives
- A) No pstack. We would have to maintain our own coding rules.
- B) pstack optional per person. This was the architect's recommendation, rejected by the PO.
- MetaGPT as the runtime. It would duplicate Claude Code.

## Consequences
- The template depends on a fast-changing plugin (versions 0.15.x), so pstack updates go through review.
- The `enabledPlugins` format must be verified during implementation.
