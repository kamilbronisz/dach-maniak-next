# Prompt 2: redesign of dach-maniak.pl (same content)

Run in the worktree `~/Firma/Dach-maniak/dach-maniak-redesigned` (branch `feat/redesigned`) with `claude --agent product-owner`, in parallel with the replica session. Paste everything below the line.

---

Goal: a new visual design for dach-maniak.pl as a static site, on the long-lived branch `feat/redesigned`, kept separate from the 1:1 replica (task 1, which runs at the same time on other branches of this repo). The content (text, photos, offer, contact data) stays the same as on the live WordPress site. SEO and GEO get better, and the site must be at least as fast as the replica's targets.
- Work only in this worktree and on branches cut from `feat/redesigned`; PRs target `feat/redesigned`, not `develop`, until I decide to promote it. Never touch the replica's branches.
- Take the content straight from WordPress, as `docs/inputs/prompt-1-replica.md` section 2 describes (REST API + `yoast_head_json`; Chrome is logged in to wp-admin). When the replica merges into `develop`, merge `develop` into `feat/redesigned` and reuse its content data, redirects, JSON-LD, Instagram pipeline, Lighthouse CI and deploy instead of keeping duplicates.
- SEO, GEO, CWV, Instagram and hosting rules: the same as prompt-1 sections 4-8, unless this file says otherwise.

## Design (ADR-0013: designer → DESIGN.md → design.md, I choose)
- Stack: same stack as the replica (Next.js static export). Switch to Astro only if a prototype of one page shows a measurable Lighthouse/JS-size gain, and show me the numbers.
- Design tools the factory already has (`docs/design-tools.md`): the `design-craft` skill (craft floor, AI-slop tells, DESIGN.md format in the google-labs `design.md` style), the hallmark "materials" catalogue (`design-craft/materials.md`), `sloplint` and the pinned Vercel Web Interface Guidelines in design QA, and the skills `frontend-design` and `web-design-guidelines`. Figma MCP only if I give a fileKey. A new logo only if I ask (the `logo-design` plugin, designer Mode 4). Not awwwards-skill: its flashy style clashes with design-craft.
- `designer`: first study 5-8 good local trade/roofing sites (Polish and EU) and summarise what builds trust: photos of real work, the phone number visible at once, the areas served, and proof of work. Then propose **3 distinct visual directions** for `DESIGN.md` (type pairing with Polish diacritics, palette, spacing, components), each with a rendered home-page mock. I pick one.
- Then a `design.md` per page: `/`, `/oferta/`, `/realizacje/`, `/kontakt/`, the privacy policy and the 404. Mobile first: a sticky call button (`tel:`), the realizacje gallery as the main proof, and a lightweight lightbox (native `<dialog>`, no library).
- Accessibility: WCAG 2.2 AA (contrast, focus, 44 px touch targets, reduced motion).

## Content stays the same (hard rule)
- Text parity test: the visible text of each page in the redesign equals the live site's (order and headings may change). Any new or changed copy is a product call, so ask me with before/after.
- URLs stay the same. A new page or a split page (for example one page per service for SEO) is a scope change: propose it to me with the expected SEO gain, never just do it.

## SEO and GEO on top of the replica
- Keep everything from the replica: RoofingContractor JSON-LD, sitemap, canonicals, OG, robots policy, 301s.
- Semantic HTML: one H1 per page, logical headings, descriptive alt text (alt text is copy, so I review it), internal links between offer and realizacje.
- Realizacje as structured proof: each project with its town, scope and materials, but only from facts I give you. If facts are missing, send me a list of questions.
- GEO: answer-first sections in plain HTML, consistent entities and NAP, and facts I confirm (years in business, area served, warranty). A visible FAQ (FAQPage schema only with visible Q&A) only with answers I write or approve.
- Performance budget as a CI gate: Lighthouse ≥ 95 on every URL, LCP < 2.5 s, CLS < 0.1, ≤ 30 KB of JS on any page, and no third-party scripts. Fonts are self-hosted and subset.

## Done when
I have accepted the chosen DESIGN.md and every design.md, design QA passes on every page at 375 / 768 / 1440 px, the text parity and the 200/301 checks pass, Lighthouse CI and the JSON-LD validation are green, and the preview is deployed for me to check before I switch production.
