# Prompt 1: static 1:1 copy of dach-maniak.pl

Run in `~/Firma/Dach-maniak/dach-maniak-next` (branch `main`) with plain `claude`. Paste: "Read prompts/1-replica.md and do it." Use plan mode first and show me the plan.

---

Goal: replace the WordPress site https://dach-maniak.pl with a static site in this repo that looks and reads 1:1 like today (same text, images, layout, URLs). It should be fast, have better local SEO and GEO, and keep the Instagram feed. No redesign here.

## Stack
- **Next.js 16 + React 19 + Tailwind v4, `output: 'export'`**, Node 24+. Static export limits: no redirects or headers from `next.config`, no middleware or ISR, and `next/image` needs a build-time optimizer or `unoptimized`.
- npm scripts: `check` (typecheck + lint + build + tests), `e2e` (Playwright against the built `out/` served locally).
- Useful skills: `vercel-react-best-practices`, `modern-web-guidance` (CWV, images, fonts), `web-design-guidelines`.

## What exists today (inventory 2026-12-10, verify it)
- WordPress + OceanWP theme + Elementor (+ Elementor Header & Footer). Plugins: Yoast SEO, Smash Balloon Instagram Feed (home), Responsive Social Slider Widget, WP Google Maps (/kontakt/), Cookie Notice, Smush, Fast Velocity Minify, 404 to Start (every 404 goes to the home page).
- Pages: `/`, `/oferta/`, `/realizacje/`, `/kontakt/`, `/privacy-policy/`. No posts. 56 media files. No contact form.
- Yoast sitemaps also list `e-landing-page`, `oceanwp_library` and `elementor-hf` URLs: find out which are indexed and 301 them.
- Problems to fix: 19-20 script tags per page, a 133 KB home page HTML, no `LocalBusiness` schema, no H1 on /oferta/ and /realizacje/, /kontakt/ and /realizacje/ reuse the home page title, phone numbers not `tel:` links, heavy map and Instagram embeds.

## How to copy
- Start with [ai-website-cloner-template](https://github.com/JCodesMore/ai-website-cloner-template) (`/clone-website https://dach-maniak.pl`, MIT), which outputs this exact stack. Read its README and code before running it, run it in its own folder, then move the output in. Its output is a first draft that must pass the checks below.
- The source of truth for text and meta is the WP REST API (`/wp-json/wp/v2/pages?_embed`, `/media`) plus `yoast_head_json`. Keep every alt text.
- No Elementor/OceanWP CSS or JS in the result: clean server components + Tailwind, and client components only where something is truly interactive. Fonts via `next/font` (latin + latin-ext, `display: swap`).
- Images: download the originals and run a build-time optimizer (AVIF + WebP, srcset, width/height).
- Name, address, phone and e-mail live in one data file used by the footer, /kontakt/ and the JSON-LD.

## Same URLs, same look
- `trailingSlash: true`, the same slugs, `<html lang="pl">`.
- `public/_redirects` (301): junk WordPress URLs (attachments, feeds, landing pages, `/wp-content/uploads/...` images Google indexed).
- Ask me: a real 404 page, or a redirect to home like today?
- Parity check: Playwright `toHaveScreenshot` of every URL, the live site against the build, at 375 / 768 / 1440 px. Animations off; Instagram, map and cookie bar masked; `maxDiffPixelRatio` ≤ 0.02 unless I accept a diff. The visible text per page must equal the live text.

## Speed (Lighthouse, mobile, every URL)
- Performance ≥ 95, LCP < 2.5 s, CLS < 0.1, TBT < 200 ms; SEO, accessibility and best practices ≥ 95.
- The hero image gets `fetchpriority="high"` and no lazy loading; everything below the fold is lazy. No jQuery or slider libraries; use CSS scroll-snap instead.
- Ask me: is a Google Maps facade (a static image plus an "Otwórz w Google Maps" link) OK? Is a cookie banner needed if the site sets no non-essential cookies?

## SEO
- Keep the current titles and descriptions, but fix the duplicates and missing H1s. Show me any wording change before you make it.
- JSON-LD graph: `RoofingContractor` (name, address with `addressCountry: PL`, telephone, url, geo, areaServed: the towns the site names, logo, image, sameAs: Instagram/Facebook/Google Business Profile), `Service` per offer item, `WebSite`, `BreadcrumbList`. Validate it.
- `app/sitemap.ts`, `app/robots.ts` (pointing to the sitemap), absolute canonicals, OpenGraph/Twitter cards with a 1200×630 image, `tel:` and `mailto:` links.

## GEO
- All content is in the static HTML.
- `robots.txt` allows the search and user bots (Googlebot, Bingbot, OAI-SearchBot, ChatGPT-User, Claude-SearchBot, Claude-User, PerplexityBot, Perplexity-User). Ask me about the training bots (GPTBot, ClaudeBot, Google-Extended, CCBot).
- The same name, contact data and sameAs everywhere. List the facts that would help (years in business, warranty, materials, FAQ) for me; don't invent them.

## Instagram
- Instagram Basic Display API is dead (Dec 2024). Use the Instagram API with Instagram Login (`graph.instagram.com`, `instagram_business_basic`). It needs a Business/Creator account and a long-lived token (60 days).
- Fetch the latest posts at build time and download the images (CDN URLs expire). Render a static grid in today's spot and style. No third-party JS.
- A GitHub Actions daily cron refreshes the token, rebuilds and deploys. If the fetch fails, keep the last feed and don't fail the build. Until I give you a token, build from a committed fixture, and tell me step by step what I must set up (account type, Meta app, token, repo secrets).

## Hosting
- Cloudflare Workers static assets (`_redirects` and `_headers` work there), deployed from GitHub Actions with `wrangler deploy`. Tell me what to set up (account, API token, preview domain). The DNS switch from WordPress is my decision later.

## Done when
Every URL passes the screenshot and text checks, Lighthouse meets the targets above on every URL, the JSON-LD validates, every old URL returns 200 or 301, and the Instagram grid renders (from the fixture until the token exists).
