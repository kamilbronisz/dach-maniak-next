# Prompt 2: redesign of dach-maniak.pl (same content)

Run in `~/Firma/Dach-maniak/dach-maniak-redesigned` (branch `redesigned`) with plain `claude`, in parallel with the copy. Paste: "Read prompts/2-redesign.md and do it." Use plan mode first and show me the plan.

---

Goal: a new, polished visual design for dach-maniak.pl as a static site, on the branch `redesigned`, separate from the 1:1 copy (which is built on `main` at the same time). The content (text, photos, offer, contact data) stays the same as on the live WordPress site. SEO and GEO get better, and it must be at least as fast as the copy's targets.

## Basis
- Stack, content source, SEO, GEO, speed, Instagram and hosting rules: the same as `prompts/1-replica.md`, except that you don't copy the look. Take the content straight from WordPress (REST API + `yoast_head_json`). Don't use the website cloner here.
- When the copy on `main` is ready, merge `main` into `redesigned` and reuse its content data, redirects, JSON-LD, Instagram pipeline and deploy instead of keeping duplicates.

## Design
- Read the `design-craft` skill first (`.claude/skills/design-craft/`: craft floor, AI-slop tells to avoid, the `DESIGN.md` format, the `materials.md` catalogue). Also use the skills `frontend-design` and `web-design-guidelines`.
- Study 5-8 good local trade/roofing sites (Polish and EU) and summarise for me what builds trust: real work photos, the phone visible at once, the areas served, and proof of work.
- Propose **3 distinct visual directions** (fonts that handle Polish diacritics, palette, spacing, components), each as a rendered home page mock I can open. I pick one, and it goes into `DESIGN.md`.
- Then build every page: `/`, `/oferta/`, `/realizacje/`, `/kontakt/`, the privacy policy and the 404. Mobile first: a sticky call button (`tel:`), and the realizacje gallery as the main proof with a lightbox on native `<dialog>` (no library).
- Accessibility: WCAG 2.2 AA (contrast, focus, 44 px touch targets, reduced motion).
- A new logo only if I ask.

## Content stays the same
- The visible text of each page equals the live site's (order and headings may change). Show me any new or changed copy, including alt text, before/after.
- URLs stay the same. A new or split page (for example one page per service) is my decision: propose it with the expected SEO gain.

## SEO and GEO on top of the copy
- One H1 per page, logical headings, internal links between oferta and realizacje.
- Each realizacja with its town, scope and materials, but only from facts I give you; send me a list of questions.
- Answer-first sections in plain HTML. A visible FAQ (with FAQPage schema) only with answers I write or approve.
- Budget: Lighthouse ≥ 95 on every URL, LCP < 2.5 s, CLS < 0.1, ≤ 30 KB of JS on any page, no third-party scripts.

## Done when
I have picked a direction, every page is built and checked at 375 / 768 / 1440 px, the text and the 200/301 checks pass, Lighthouse and the JSON-LD validation are green, and a preview is deployed for me to check.
