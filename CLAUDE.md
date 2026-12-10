# dach-maniak-next

A static rebuild of https://dach-maniak.pl (a Polish roofing company, today on WordPress). Two tracks:
- `main`: a 1:1 copy of the live site, faster and with better SEO/GEO. Brief: `prompts/1-replica.md`.
- `redesigned`: a new visual design with the same content. Brief: `prompts/2-redesign.md`.

## Rules
- The output must be a pure static site (`out/`), hostable on any static host. No server, no client-side content fetching.
- The content (text, photos, contact data) comes from the live site. Never invent or rewrite copy: ask me first, showing before/after.
- The site is in Polish (`<html lang="pl">`); code, commits and comments are in English.
- Check a library's current API with Context7 before using it.
- Commit after each finished step that builds and passes its checks. Don't push; I push.
- WordPress admin: Chrome is logged in to https://dach-maniak.pl/wp-admin/ (use Claude in Chrome). Read only; never change anything in WordPress.
