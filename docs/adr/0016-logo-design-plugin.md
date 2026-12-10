---
status: accepted
date: 2026-11-04
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-016 (PO: recommended, 2026-11-04), RP-001 (docs/architecture/rule-proposals.md), docs/logo-design.md, docs/design-tools.md (kaankiziltug/logo-design-skill), PO request in chat 2026-11-04
supersedes: []
---
# 0016. The `logo-design` project plugin for designer mode 4 (brand mark)

## Context
On 2026-11-04 the PO asked for a way to create the product logo from project data, connected to the `designer` agent. RP-001 proposes mode 4 for the designer (brand mark, logo), and `docs/logo-design.md` describes how this mode fits into the factory. The mode is based on [kaankiziltug/logo-design-skill](https://github.com/kaankiziltug/logo-design-skill) (MIT, v1.4.5, commit `1ec463a`).

What the repo contains:
- `SKILL.md` with the workflow: brief → research → 3 SVG concepts → tests → checkpoint with the PO → kit;
- `references` files;
- dependency-free Python 3 scripts: `svg_audit`, `preview_sheet`, `concept_sheet`, `render_png`, `presentation_board`, `export_variants`, `search_library`;
- a library of about 1400 real SVG logos to learn from (13 MB). They are trademarks of their owners.

The scripts are the main value, because they give a machine check of the SVG and renders that the designer looks at. We already have much of the craft rules themselves in `design-craft`.

ADR-0011 requires a separate ADR for every new plugin in the project. ADR-0013 and ADR-0015 installed nothing and kept pinned copies in the repo (the `sloplint` pattern).

## Decision
Proposed option A: the project plugin `logo-design@logo-design-skill`, enabled in `.claude/settings.json`:
- `extraKnownMarketplaces` gets `logo-design-skill` with the GitHub source `kaankiziltug/logo-design-skill`;
- `enabledPlugins` gets `"logo-design@logo-design-skill": true`.

The designer loads the skill as `logo-design:logo-design` only in mode 4 (RP-001). The version we use (v1.4.5, `1ec463a`) is recorded in `docs/design-tools.md`.

The plugin does not change the chain from ADR-0013. The logo is a product call: the designer proposes 3 concepts, the skill's checkpoint is `/po-question`, and the PO chooses. Brand colours become tokens in `DESIGN.md`.

### Conflicts and how they were resolved
- **A vs ADR-0013/ADR-0015 ("we install nothing, pinned copies").** Those ADRs covered specific repos: impeccable, taste-skill, hallmark. They rejected them because hooks ran a binary on every edit, edited code or brought needless weight. This plugin has no hooks, does not touch application code and works only in mode 4. There is no general ban on plugins: ADR-0011 allows new plugins through a new ADR. We limit the risk of not pinning with the version recorded in `design-tools.md` (see Consequences).

## Rejected alternatives
- B) A pinned copy in `.claude/skills/logo-design/`, like `sloplint`. The result would be reproducible, but 13 MB of other people's SVGs, which are trademarks, would land in the template repo. Every user of the template would get them in their git history.
- C) Install nothing and move the rules into `design-craft`. We lose the scripts (SVG audit, test sheets, icon export), and they are the main value. The designer would have to check the logo by eye.

## Consequences
- The change in `.claude/settings.json` and in `.claude/agents/designer.md` goes through a maintenance run (ADR-0012), after the PO accepts this ADR and RP-001. The text to paste is in RP-001.
- The machine needs `python3` (3.9+) and any SVG renderer; headless Chrome is enough. Without a renderer, the designer writes "not rendered" and does not claim the tests passed.
- The skill does not check trademarks. Every time, the designer recommends a professional trademark search and an image search before the logo is used. Logos from the library are for learning only and are never copied.
- A plugin update from the marketplace may change its behaviour. The version and commit in `docs/design-tools.md` are the reference point. When the plugin shows a different version, the designer reports it, and moving to the new version goes through as a normal change that updates the row in `design-tools.md`.
- Every user of the template gets the same plugin, so mode 4 works the same everywhere (the same reason as in ADR-0011).
- `docs/sources.md` does not change, because design sources have one home in `docs/design-tools.md`, where the row already exists. After acceptance and the maintenance run, the row's status changes from `Proposed` to `In use`.
