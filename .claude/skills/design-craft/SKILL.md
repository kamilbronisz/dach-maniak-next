---
name: design-craft
description: Use when designing UI or checking a UI diff (designer in any mode, reviewer on a diff that touches user-facing UI). Craft floor for modes, typography, colour, layout, components and states, motion, UX writing, AI-slop tells to refuse, and the DESIGN.md format (ADR-0013).
---

# Design craft

The floor every design and every UI diff must clear. Sources (adapted, not installed): [impeccable](https://github.com/pbakaus/impeccable) (Apache-2.0), [taste-skill](https://github.com/leonxlnx/taste-skill) (MIT), [hallmark](https://github.com/nutlope/hallmark) (MIT, commit `4f6a46c`), the [Google design.md spec](https://github.com/google-labs-code/design.md), and the Vercel Web Interface Guidelines pinned in `web-interface-guidelines.md` next to this file. Research: `docs/research/2026-10-31-designer-agent-draft.md`, `docs/research/2026-10-31-maintenance-run-1-draft.md`.

DESIGN.md overrides this file wherever the PO accepted something different. Craft rules are not product calls; a rule here that conflicts with a PO decision is a question, not a finding.

## 0. Mode first

Pick one mode per surface and design for it: **Operate** (app UI: "the tool should disappear into the task"), **Read** (docs, long text), **Persuade** (marketing), **Experience** (galleries). Most product UI is Operate. If the brief pins a direction, the brief wins over taste.

In Persuade mode, the headline, one sentence and the primary action are visible on a 1280×800 screen without scrolling, at about 80 words per screen.

## 1. Typography

- One family is often right; two at most. Display faces never in labels, buttons or data.
- Fixed rem scale with a 1.125–1.2 ratio in product UI. Five sizes per screen is the ceiling.
- Body 16px or more (dense app text no smaller than 13px; nothing under 11px), line height 1.45–1.6, 45–75 characters per line.
- Left-aligned by default. Headings at most two lines at every width. Tabular figures for numbers in tables, right-aligned.
- When the choice is free, avoid the default model faces (Inter-as-display, Space Grotesk, DM Sans, Plus Jakarta Sans, Playfair, Fraunces, IBM Plex).

## 2. Colour

- Choose a strategy first. Default for product UI: Restrained (one ground, one ink, one accent).
- Accent only on primary actions, the current selection and state indicators. Never as decoration.
- Neutrals are tinted toward the accent hue at low chroma; no pure black or white outside the token block. In a Restrained palette the accent covers under about 5% of the screen.
- Semantic tokens over primitives: every surface has its on-colour (`surface` / `on-surface`). One ink ladder and one surface ladder; don't skip levels.
- Contrast (WCAG 2.2 AA): 4.5:1 for text, 3:1 for large text and UI parts. Secondary text on a coloured surface is tinted from that surface, never plain grey.
- Dark mode is designed on its own, not inverted. Colour is never the only cue.
- Status uses pale tints with dark text. Red is a signal, not a texture. Charts: one hue per series, four at most.

## 3. Layout and spacing

- A 4-unit base scale. Tight groups, generous separation, more space above a heading than below it.
- Group by proximity before adding containers, then escalate only as needed: whitespace → hairline rule → tinted well → card. A card holds content that is separately interactive. Separate surfaces by a step in tone; a border or a shadow, never both. Shadows only on what floats (menus, dialogs, popovers). Nested radii are concentric (inner = outer − padding).
- One grid. Responsive change is structural (collapse, reorder, hide secondary), not fluid scaling.
- Touch targets at least 44×44; 24×24 minimum on pointer-only UI.
- Squint test: the first thing the eye lands on is the most important thing on the screen.

## 4. Components and states

- Every interactive component: default, hover, focus-visible, active, disabled, loading; plus error, selected and empty where they apply.
- Every screen: loading, empty, error, partial data, long content; permission denied and offline where relevant.
- Skeletons for loading content, not spinners in the middle of it. Loading text names the real operation; no fake progress.
- Empty states teach the interface: keep the frame and say what to do next, not "nothing here".
- Zero is shown as a zero; missing data is a dash; long content and truncation are designed.
- Destructive actions: undo first; otherwise a confirmation that names the object and the consequence.
- One filled primary action per screen; secondaries are never louder. Delete is secondary unless it is the screen's main action.
- An input is as tall as the button beside it. Focus is an outline, never a change of border width. Disabled is never shown by opacity alone. Helper and error text have reserved space, so nothing jumps.
- A form never shows success without a real request behind it. Toasts are for failures and for effects the user cannot see, never to celebrate what is already on screen.
- Don't reach for a modal first. Don't reinvent standard affordances. If a control needs an explanation beside it, redesign the control.

## 5. Motion

- Transform and opacity only. 100–150ms feedback, 150–300ms state change, 300–500ms overlays; exits faster than entrances.
- Ease-out curves, no bounce or elastic by reflex. No orchestrated page-load sequences. Always a reduced-motion variant.
- Focus rings appear instantly, never animated. Tooltips wait 800–1000ms on hover and 0ms on focus. Auto-rotating content pauses on hover and focus.

## 6. UX writing (proposals; copy is a PO call)

- Buttons are a verb plus an object ("Save draft"), never Yes/No/OK/Submit. The same term for the same concept everywhere.
- Placeholders are not labels. Errors say what failed, why, and how to recover, next to the field.
- Sentence case by default. No "Welcome to…", "X, reimagined", "The AI-powered platform for…", "Fast. Simple. Secure." tricolons.
- Never invent proof: no fake customers, quotes, logos, statistics or realistic user names. Use clearly labelled placeholders.

## 7. Slop tells: refuse them

Identical icon+heading+text card grids · nested cards · hero-metric KPI cards with an icon in a tinted circle · a sparkline on every KPI · eyebrow/kicker labels · 01/02/03 numbering · gradient text · glassmorphism · purple-to-blue gradients · coloured side-stripe borders · ghost cards (1px border plus wide soft shadow) · monospace as a "technical" costume · emoji in place of icons · "Welcome back, Alex 👋" · rainbow charts · zebra tables with uppercase headers · the default "cream ground, serif display with italic accent" look · tracked-caps labels (small, uppercase, letter-spaced) · one italic or accent-coloured word in a heading · middle-dot meta strings, arrows glued to link text, decorative status dots · glow and wash (aurora or mesh blobs, orbs, coloured glow shadows) · hand-drawn browser or OS chrome and device frames · a styled-div imitation of a product that exists and could be captured · the same hover lift on every card, or hover on what is not interactive · a framework's stock swatch (default indigo or slate) as the brand colour · zero-chroma greys beside a hued accent · one fact repeated in four or more places.

## 8. DESIGN.md format

Google design.md spec (`version: alpha`). DESIGN.md sits in the repo root and is the single home of every token value (ADR-0013).

- YAML front matter: `version`, `name`, `description`, `colors`, `typography` (named levels with fontFamily, fontSize, fontWeight, lineHeight, letterSpacing), `rounded`, `spacing`, `components`.
- Components reference tokens (`"{colors.primary}"`), never inline values. Each state is its own entry (`button-primary-hover`, `-focused`, `-disabled`).
- Body sections in this order (omit, never reorder): Overview, Colors, Typography, Layout, Elevation & Depth, Shapes, Components, Do's and Don'ts. Then our additions: Motion, States & Patterns, Responsive Behavior, Themes, Copy Style, Figma Mapping, Known Gaps.
- Do's and Don'ts are testable ("Use {colors.primary} only for the primary action").
- Figma Mapping: Figma variable and component names equal the token and component keys; light/dark are variable modes.
- Known Gaps lists what is not designed yet, instead of inventing it.

## 9. Checking a web UI

On a web stack, check changed UI files against `web-interface-guidelines.md` (next to this file) and report in its format. Never fetch the guidelines at runtime.

Design QA (designer mode 3) also runs the pinned hallmark linter on the changed UI files when Node is available:
`node .claude/skills/design-craft/sloplint/sloplint.mjs <changed UI files> --scope app --json`. Use `--scope page` for Persuade-mode pages. Add `--render --url <dev URL>` only when the app runs and `puppeteer-core` and Chrome are already present; never install them.
- Ignore gate 20 (the hallmark stamp). Gate 19 (copy tells) is a note for the PO, never a finding, because copy is a PO call.
- A FAIL or REFLEX becomes `must_fix` only when it breaks a rule in this file, DESIGN.md or design.md. Cite the gate ID and that rule. Everything else goes to notes.
- Exit 1 means the linter found something, not that it broke. With no Node or no web UI, report `sloplint not run: <reason>`.

## 10. Materials (how a visual direction is described)

A direction proposed to the PO is a *material*: what the product is made of, never what is on the page. Fields: paper (light | mid | dark, plus hue), ink, display and body faces (class and face), accent (hue, and where it may appear), colour strategy (Restrained | Committed | Full palette | Drenched), surfaces (rules, radius, depth), motion (one line), voice (one line), and 3–5 do-nots. A material never fixes layout, sections, components or copy. Proposals differ in at least two of: paper band, face class, accent hue, strategy. None of them is a §7 look. Starting points: `materials.md` next to this file; §1 and §7 win over any entry there. The chosen material becomes the DESIGN.md Overview and its tokens.
