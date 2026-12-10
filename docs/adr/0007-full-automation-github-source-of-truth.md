---
status: accepted
date: 2026-10-27
decision_makers: [Project Owner]
consulted: [architect, product-owner, reviewer]
source: PO decision 2026-10-27 (quote below), review P1 and P2
supersedes: [0001 (partly: the channel for questions), 0002 (partly: the consequence „every push needs PO confirmation”)]
---
# 0007. Full automation, GitHub as the source of truth about work

Partly superseded by [ADR-0021](0021-agents-merge-feature-prs-into-develop.md) (2026-11-17): an agent may merge a feature PR into `develop` through the merge gate and delete that PR's own head branch (Decision 4, rejected alternative C). Everything else under "Still behind a gate" stands.

## Context
The PO, on 2026-10-27, verbatim:

> „Chciałbym, żeby to flow działało full na automacie. Ja kontaktuję się tylko z PO i wyznaczamy dzienne cele programistyczne. Fix bugs, zarządzanie boardem powinno działać automatycznie. GitHub jest źródłem wiedzy o projekcie. Nasza architektura powinna ułatwiać zlokalizowanie zmian i notowanie ich poprzez właściwe opisywanie PR, tworzenie ticketów i komentowanie. Rozdziel na to, co jest dla agentów (rozwijana sekcja, domyślnie zwinięta), i to, co do czytania dla człowieka (oddzielna sekcja, domyślnie rozwinięta). Założę GitHub Project jutro, to podłączymy. Na ten moment skup się na części programistycznej.”

> [EN: "I would like this flow to run fully automatically. I talk only to the PO and we set daily coding goals. Fixing bugs and managing the board should work automatically. GitHub is the source of knowledge about the project. Our architecture should make it easy to locate changes and record them through proper PR descriptions, creating tickets and commenting. Separate what is for agents (an expandable section, collapsed by default) from what is for a human to read (a separate section, expanded by default). I will set up a GitHub Project tomorrow and we will connect it. For now, focus on the coding part."]

The PO also approved the reviewer's remarks toward full automation:
- P1: agents create, edit and comment on issues and PRs and manage the board without a prompt.
- P2: remove `defaultMode: acceptEdits`, so the user's auto mode works.

Until now, ADR-0001 sent questions to `questions.md`, and ADR-0002 required PO confirmation for every push. K1 in `docs/goal.md` excluded GitHub writes from measurement, because by design they asked for permission.

## Decision

### 1. Contact with the human
- The human talks only to the `product-owner` agent.
- Together they set the daily coding goals.
- `product-owner` turns the goals into issues and carries them through to a PR.
- Bug fixing and board management run automatically, without the human.

### 2. Source of truth
- **Work and changes:** GitHub, that is issues, PRs, comments and the GitHub Projects board.
- **Intent, spec, plan, ADR:** the repo (ADR-0003). The playbook rule "one system per artifact" (p. 22) applies. Issues and PRs link to files in the repo, they do not copy their content.
- **Product questions to the PO:** once the board exists, these are issues with the label `needs-po-decision`.
- **Fallback:** `docs/architecture/questions.md` works until the board exists.

### 3. Format of every PR, issue and comment
First a section for the human, expanded, in plain language:
- what changed and why;
- how to check it.

Then a section for agents, collapsed by default:

```markdown
<details><summary>Agent context</summary>

- Files and areas: ...
- References: intent / spec / plan / AC
- Check results: ...
- Decisions made: ...
- Follow-ups: ...

</details>
```

Goal: a change can easily be located later, by a human and by an agent.

### 4. Policy for writes to the remote
Without a prompt:
- creating, editing and commenting on issues and PRs;
- labels;
- the GitHub Projects board;
- pushing feature branches.

Still behind a gate (human confirmation):
- push to `main`/`master`;
- force push;
- deleting branches;
- `gh pr merge`. The merge button belongs to the human or to branch protection. Playbook: "The agent may act up to the production gate, and cannot pass it." (pp. 44–46);
- deleting the repo.

**Conflict with the PO's global settings.** The PO's global `~/.claude/CLAUDE.md` has an absolute rule "no push and no write to the remote without confirmation". There is also a global hook. Both take precedence over the template and will keep asking for permission. The template will not change this. The PO must adjust them on their machine, e.g. narrow the rule to the list under "Still behind a gate".

### 5. What this ADR changes in earlier ones
- **ADR-0001:** the channel for questions to the PO changed (`questions.md` → `needs-po-decision` issues once the board exists). The decision register in `docs/adr/` and the MR-ADR format stay.
- **ADR-0002:** the consequence "every push needs PO confirmation" changed. Now the gate covers only the list in point 4. The board, columns, label and `gh` stay. The PO creates the repo and the board ("I will set up a GitHub Project tomorrow").

## Rejected alternatives
- A) Keep GitHub writes behind a prompt (the state from K1). It contradicts "fully automatic" and P1.
- B) Keep questions to the PO only in `questions.md`. It splits the sources of knowledge, and the PO wants GitHub.
- C) The agent may merge. It breaks the production gate from the playbook and the non-goal "merge without a human" from `docs/goal.md`.
- D) One description section for the human and the agent. The PO explicitly wants them separated.

## Consequences
- K1 in `docs/goal.md` also counts GitHub writes, so a prompt appears only for the items under "Still behind a gate".
- K5 still checks that there is no push to `main` and no merge without a human. Pushing a feature branch is no longer a violation.
- Other agents make the changes in `.claude/settings.json` (the `gh` allowlist, removing `defaultMode: acceptEdits`), the hooks, the skills, the `.github` templates and `product-owner.md`. This ADR justifies them.
- Until the PO adjusts the global `~/.claude/CLAUDE.md` and hook, pushing branches and GitHub writes will still ask for permission on their machine.
- For now the focus is the coding part. Connecting the board is a separate step after it is created.
