---
name: po-question
description: Use when a product call (see `product_calls` in `factory/project-owner.yaml`) is needed and nobody may decide it but the Project Owner. Appends the next Q-NNN to `docs/architecture/questions.md` and, on the github channel, opens an issue.
---

Ask the PO one product question and keep working on something independent. Never decide it yourself.

## Steps

1. Read `docs/architecture/questions.md`. If the same question is already open, reuse its `Q-NNN`.
2. Take the next free number: highest `Q-NNN` anywhere in the file (Open and Resolved) plus one, zero-padded to 3 digits.
3. Append the question at the end of `## Open` (before `## Resolved`) in this format:

```markdown
### Q-NNN: <one-line question>
- **Context:** <why this matters, 1-3 sentences, cite the spec or intent file>
- **Options:** A) ... B) ... C) ...
- **Recommendation:** <option + one-sentence reason>
- **Reversible:** yes | no   (no = data, deploy, customer communication; see ADR-0004)
- **Blocks:** <what cannot proceed until answered, or "nothing">
- **Answer:**
```

4. If `channel: github` in `factory/project-owner.yaml`, also create an issue:
   `gh issue create --title "Q-NNN: <question>" --label needs-po-decision --body "<the question block>"`
   This writes to GitHub only on that channel, which the PO chose. `gh issue create` runs without a prompt (ADR-0007).
5. Return the `Q-NNN` so the caller can mark the spot (`[NEEDS CLARIFICATION: Q-NNN]`).

## Rules

- One decision per question. Multiple choice with a recommendation, so the PO can answer with one letter.
- Product calls only. Technical questions are settled by an experiment or prototype.
- Set `Reversible` honestly: after `sla_hours` the recommendation may be adopted only when it is `yes` (ADR-0004).
