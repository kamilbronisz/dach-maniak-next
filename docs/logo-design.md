# Logo design with the `logo-design` skill

How the `designer` agent makes the product's logo from the project's own details, using [kaankiziltug/logo-design-skill](https://github.com/kaankiziltug/logo-design-skill) (MIT, v1.4.5, commit `1ec463a`). Status: **In use** ([ADR-0016](adr/0016-logo-design-plugin.md), [RP-001](architecture/rule-proposals.md), Q-016). Before RP-001 was applied, the designer had no logo mode; now it has Mode 4 (brand mark) and the plugin is enabled in `.claude/settings.json`.

## What the skill does

A senior-identity-designer workflow that ends in real files: brief → research → 8–12 one-line concepts → three built as geometric SVG (black first) → tests (16 px, one colour, reversed, mirror, shelf test against competitors) → **checkpoint: show three concepts and stop** → only after a "yes", the kit (colours, lockups, small-size cut, favicon/app/web icons, presentation board with mockups, one-page usage guide).

It ships dependency-free Python 3 scripts (`svg_audit`, `preview_sheet`, `concept_sheet`, `render_png`, `presentation_board`, `export_variants`, `search_library`) and a study-only library of 1,400+ classified real-world SVG logos (13 MB). Library logos are other companies' trademarks: study them, never trace them (designer hard rule 3).

## How it fits the factory

A logo is a product call (brand, user-facing), so the PO chooses and the designer proposes. The skill's own phases map onto the factory like this:

| Skill phase | In this factory |
|---|---|
| 1. Discovery → brief | Read from `PRODUCT.md` (users, context of use, brand commitments, languages) and `intent/`/`specs/` for what the product does. Never guess the name, the 3–5 brand adjectives, competitors or colour constraints: each missing one is a `/po-question`. Write the brief to `brand/logo/brief.md`. |
| 2. Research & strategy | `search_library.py --industry <closest> --summary`; list the category's clichés in the brief as off-limits. |
| 3–5. Concepts, SVG build, test & refine | Designer works in `brand/logo/concepts/` (`<concept>-v1.svg`, `-v2.svg` …). Runs `svg_audit.py` and `preview_sheet.py` at least twice and looks at the renders. |
| 6. Concept checkpoint | `concept_sheet.py … --greyscale -o brand/logo/concepts/concepts.png`, then a `/po-question` with the three concepts (one line each, one honest risk each) and a recommendation. The designer stops here. |
| 7. Kit | Only for the direction the PO picked. Masters and exports go to `brand/logo/`. Brand colours become **DESIGN.md tokens** (a token value lives only in DESIGN.md), and DESIGN.md links the logo files. Usage rules (clear space, minimum size, misuse) go in DESIGN.md's prose, not in a second guide. |

The logo work runs as designer **Mode 4 (brand mark)** before or alongside Mode 1 (design system), because the logo's colours seed the palette. App-icon and favicon exports also follow the app icon rules in the design knowledge center, [`design-knowledge/apple-hig.md`](design-knowledge/apple-hig.md) (RP-003).

## How to run it

### 1. Install (done, RP-001)

The project plugin keeps the 13 MB library out of the repo. `.claude/settings.json` has:

```json
"extraKnownMarketplaces": {
  "logo-design-skill": { "source": { "source": "github", "repo": "kaankiziltug/logo-design-skill" } }
},
"enabledPlugins": { "logo-design@logo-design-skill": true }
```

ADR-0016 records this plugin (ADR-0011 requires an ADR per project plugin). Then the designer loads the skill as `logo-design:logo-design`.

### 2. Make the project details available

Before the first run, the PO answers (or the designer asks through `/po-question`):

- Exact product name and spelling (and whether the logo is a wordmark, a symbol, or both, or "designer recommends").
- What the product does, in one sentence, and for whom (`PRODUCT.md`).
- 3–5 brand adjectives (the most valuable input).
- 2–5 competitors or neighbours on the shelf.
- Constraints: required or banned colours, existing equity to keep, where it must work (app icon, favicon, print, merch), and the clichés to avoid.

### 3. Ask for it

From the main `product-owner` session:

> Designer, mode brand mark: create the logo for <product> from PRODUCT.md. Stop at the concept checkpoint.

After the PO picks a concept in the `/po-question`:

> Designer, mode brand mark: build the kit for concept <B>; add the colours to DESIGN.md.

### 4. What the PO gets

- At the checkpoint: `brand/logo/concepts/concepts.png` (three concepts, greyscale, with real 64/32/16 px sizes) and the question with a recommendation.
- After the kit: `brand/logo/` with symbol and lockup masters (SVG), black/white/mono variants, `favicon.ico` + PNG icon set + `site.webmanifest` + `<head>` snippet, presentation board slides, and DESIGN.md updated with the brand tokens and logo usage rules.

### Requirements on the machine

- `python3` (3.9+). No pip packages.
- A renderer for looking at the SVGs: one of `cairosvg`, `rsvg-convert` (`brew install librsvg`), Inkscape, or headless Chrome. Chrome is enough. Without one, the designer must say "not rendered".

## Limits the designer states every time

- No trademark clearance: recommend a professional trademark search and a reverse image search before use.
- Font licences must allow logo use; finished marks have letters converted to paths.
- Tests not run are not claimed.
