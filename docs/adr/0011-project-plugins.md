---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect]
source: Q-010 (PO: recommended, 2026-10-27), docs/research/2026-10-27-plugins-and-teachers-web.md
supersedes: []
---
# 0011. Project plugins: pstack and security-guidance

## Context
pstack is the base (ADR-0005). The PO has private plugins (superpowers, mattpocock-skills, ponytail) that fire on the same tasks. Superpowers forces a conversation before work, which slows automation (ADR-0007). Other users of the template don't have these plugins, so the factory would behave differently for each of them. security-guidance runs an automatic security review without prompts.

## Decision
`.claude/settings.json` → `enabledPlugins`:
- enabled: `pstack@cursor-plugins`, `security-guidance@claude-plugins-official`;
- disabled in this project: `superpowers@claude-plugins-official`, `mattpocock-skills@claude-plugins-official`, `ponytail@ponytail`.

Outside this project, the PO's plugins work as before.

## Rejected alternatives
- A) pstack only. No automatic security review.
- C) Keep the private plugins and let CLAUDE.md say which one wins. Precedence lives only in text, and behaviour depends on the machine.

## Consequences
- A change to `.claude/settings.json` goes through the human (`human-actions.md`, HA-010).
- security-guidance needs Python and adds LLM calls (cost, ADR-0008).
- A new plugin in the project needs a new ADR.
