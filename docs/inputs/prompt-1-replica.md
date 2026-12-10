# Prompt 1: static 1:1 replica of dach-maniak.pl

Run in `~/Firma/Dach-maniak/dach-maniak-next` with `claude --agent product-owner`. Paste everything below the line.

---

Goal: replace the WordPress site https://dach-maniak.pl with a static site in this repo that looks and reads 1:1 like today (same text, images, layout, URLs), but is fast, has better local SEO and GEO, and keeps the Instagram feed. Redesign is NOT part of this feature; it comes later as its own feature.

## 0. Product setup first (MANUAL.md section 2, steps 3-4), its own PR
- `factory/project-owner.yaml`: ask me for `name` and the board (a new GitHub Project for this repo; never reuse board 5). Prune `human-actions.md` of factory-only entries; ask me if unsure.
- Stack: **Next.js 16 + React 19 + Tailwind v4 with `output: 'export'`** (a pure static `out/` folder, hostable anywhere). Reason: the factory already reserved [ai-website-cloner-template](https://github.com/JCodesMore/ai-website-cloner-template) (`docs/design-tools.md`, "use it when we need to copy an existing website", PO 2026-10-31), and it outputs exactly this stack. Node 24+. Check every Next.js API with Context7 first (static export limits: no redirects or headers from `next.config`, no middleware or ISR, and `next/image` needs a build-time optimizer or `unoptimized`). Astro would ship less JS; it is the alternative only if the Lighthouse gate in section 4 cannot be met. Settle that with a measurement, not an opinion.
- `scripts/check` = format check + `tsc --noEmit` + lint + `next build` + unit tests; `scripts/format` = prettier; `scripts/e2e` = Playwright Test (factory source "Playwright Test, playwright-cli", Proposed for web `run`/`snapshot`) against the static `out/` served locally, honouring the `<slug>:AC-n` / `area:<x>` tags.
- Reuse what the factory already lists before adding anything new: the skills `vercel-react-best-practices` (Next.js performance), `modern-web-guidance` (CWV, images, fonts) and `web-design-guidelines` / the pinned Vercel Web Interface Guidelines in `design-craft`; for design QA, `sloplint` from `design-craft`. Every new outside source (the cloner, Instagram API, Cloudflare, any npm library) gets its row in `docs/sources.md` / `docs/design-tools.md` with the `add-source` skill in the same PR; move the cloner from Reserved to In use.
- Fill `night_stop` paths (`.github/workflows/**`, `wrangler.*`, `public/_redirects`, `public/_headers`, `package.json`, lock file).

## 1. What exists today (inventory done 2026-12-10, verify it)
- WordPress + OceanWP theme + Elementor (+ Elementor Header & Footer). Plugins: Yoast SEO, Smash Balloon Instagram Feed (home), Responsive Social Slider Widget, WP Google Maps (/kontakt/), Cookie Notice, Smush, Fast Velocity Minify, 404 to Start (every 404 goes to the home page).
- Pages: `/`, `/oferta/`, `/realizacje/`, `/kontakt/`, `/privacy-policy/`. No posts. 56 media files. There is no contact form.
- Yoast sitemaps also list `e-landing-page`, `oceanwp_library` and `elementor-hf` sitemaps: find out which of those URLs are indexed and 301 them.
- Known problems: 19-20 script tags per page, a 133 KB home page HTML, no `LocalBusiness` schema (only WebSite/WebPage/BreadcrumbList), no H1 on /oferta/ and /realizacje/, /kontakt/ and /realizacje/ share the home page title, phone numbers are not `tel:` links, the map and Instagram are heavy embeds.

## 2. How to copy the site (no hand-retyping)
- Start with the cloner's `/clone-website https://dach-maniak.pl` for routes, assets, fonts, components and its visual compare. Read its README and code before running it (a downloaded tool; run it in its own folder, then move the output in). Treat its output as a first draft that has to pass the gates below.
- Cross-check the text against the WP REST API (`/wp-json/wp/v2/pages?_embed`, `/media`) and take the Yoast metadata from `yoast_head_json`. Keep every alt text. The API, not the cloner, is the source of truth for text and meta.
- No Elementor/OceanWP CSS or JS bundles in the result: clean React server components + Tailwind; client components only where something is truly interactive. Self-host the fonts with `next/font` (latin + latin-ext subset, `display: swap`).
- Images: download the originals and run a build-time optimizer for static export (AVIF + WebP, srcset, width/height). Verify the library with Context7 before you add it.
- The NAP (company name, address, phone, e-mail) comes from the live site, in one data file used by the footer, /kontakt/ and the JSON-LD. Ask me whether it matches the Google Business Profile exactly.

## 3. Same URLs, same look
- `trailingSlash: true` (WordPress style, emits `/x/index.html`), the same slugs, `<html lang="pl">`.
- `public/_redirects` (301s): Yoast/attachment/feed/landing-page junk URLs, and `/wp-content/uploads/...` image URLs that Google indexed. A real 404 page replaces the "404 to Start" plugin: this is a product call, so ask me (404 page with links, or a redirect to home).
- Visual parity gate: a Playwright `toHaveScreenshot` diff of every URL, the live site against the build, at 375 / 768 / 1440 px. Animations off; Instagram, map and cookie bar masked; `maxDiffPixelRatio` ≤ 0.02 unless I accept a diff. Text parity: the extracted visible text per page equals the live text.

## 4. Core Web Vitals (lab, mobile, Lighthouse CI on every PR)
- Performance ≥ 95, LCP < 2.5 s, CLS < 0.1, TBT < 200 ms on every URL; SEO, accessibility and best practices ≥ 95.
- The hero image gets `fetchpriority="high"` and no lazy loading; everything below the fold is lazy. No jQuery or slider libraries; use CSS scroll-snap instead.
- Google Maps becomes a facade: a static map image plus a "Otwórz w Google Maps" link (or click-to-load). This is a UX call, so ask me.
- Cookie banner: if the new site sets no non-essential cookies and has no trackers, it may not need one. Ask me; don't decide.

## 5. SEO (keep what ranks, fix the gaps)
- Keep the current titles and descriptions, but fix the duplicates and missing H1s. Any wording change is copy, so ask me and show before/after.
- JSON-LD with one `@id` graph: `RoofingContractor` (name, address with `addressCountry: PL`, telephone, url, geo, areaServed: Lublin, Lubartów and the towns the site names, openingHours if known, logo, image, sameAs: Instagram/Facebook/GBP), `Service` nodes for the offer items, `WebSite`, `BreadcrumbList`. Validate with the schema.org validator and the Rich Results Test.
- `sitemap.xml` and `robots.txt` as static metadata routes (`app/sitemap.ts`, `app/robots.ts`), with `robots.txt` pointing to the sitemap, with the sitemap, absolute canonicals, OpenGraph + Twitter cards with a 1200×630 image, `tel:` and `mailto:` links.

## 6. GEO (evidence-based only)
- All content is in the static HTML (true with `output: 'export'`; never fetch content on the client).
- `robots.txt` allows the search and user bots: Googlebot, Bingbot, OAI-SearchBot, ChatGPT-User, Claude-SearchBot, Claude-User, PerplexityBot, Perplexity-User. Whether to allow the training bots (GPTBot, ClaudeBot, Google-Extended, CCBot) is my call; ask me.
- Entity consistency: the same name, NAP and sameAs everywhere. Adding facts (years in business, warranty, materials, FAQ) is new content and out of scope here. List what would help in a follow-up issue for me.
- Skip llms.txt as a "GEO measure" (no major engine reads it). Adding a tiny one is fine if it costs nothing.

## 7. Instagram feed
- Instagram Basic Display API is dead (Dec 2024). Use the **Instagram API with Instagram Login** (`graph.instagram.com`, `instagram_business_basic`). It needs a Business/Creator account and a long-lived token (60 days).
- Fetch the latest N posts at build time and download the images locally (CDN URLs expire). Render a static grid in the same spot and style as today, linked to the posts. Zero third-party JS.
- GitHub Actions: a daily cron that refreshes the token (`refresh_access_token`), rebuilds and deploys. The token lives in a repo secret. If the fetch fails, the build keeps the last committed feed and does not fail.
- Human actions for me (`human-actions.md`): switch the account to Business/Creator if needed, create the Meta app and token, and add the repo secrets. Until then, build from a committed fixture.

## 8. Hosting and cut-over
- Target: **Cloudflare Workers static assets** (supports `_redirects` and `_headers`), deployed from GitHub Actions with `wrangler deploy`, so builds don't use the host's build quota. `_headers`: long cache for hashed assets, plus security headers.
- Human actions for me: the Cloudflare account and API token, the preview domain, and later the DNS switch of dach-maniak.pl. Keep WordPress untouched; the cut-over is my decision after I check the preview.
- After the cut-over, a `check-before-main` issue: Search Console (submit the sitemap, check coverage and the 301s), the PageSpeed Insights field data after 28 days, and GBP NAP.

## Done when
Every URL on the preview matches the live site (screenshot and text gates pass), Lighthouse CI meets section 4 on every URL, JSON-LD validates, every old URL is 200 or 301 (never a 404 to an indexed URL), the Instagram grid renders from the API (or the fixture until the HA is done), and the cron workflow is green.
