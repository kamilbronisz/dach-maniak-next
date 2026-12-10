# Design knowledge center

Reference digests the `designer` agent reads for platform and brand guidance, in Mode 1 (design system), Mode 2 (design for a change), Mode 3 (design QA) and Mode 4 (brand mark, with the `logo-design` skill). They add to `design-craft`; they don't replace it. If a digest and `design-craft` disagree, `design-craft` wins unless the product ships on that platform. The designer then follows the platform rule and notes the conflict in `design.md`.

Each digest is in our own words and links to its source. Re-read the source before relying on a number that may have changed. Every digest also has a row in [`design-tools.md`](../design-tools.md).

| Digest | Source | Read it when | Read on |
|---|---|---|---|
| [`apple-hig.md`](apple-hig.md) | [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/) | Any mode when `PRODUCT.md` lists an Apple platform; Mode 4 always (app icon section); general-practice rules (accessibility, colour, typography, layout) in any mode | 2026-11-05 |

## Adding a digest

1. Write `docs/design-knowledge/<source>.md`: source link, date read, when to read it, one section per topic with checkable rules, each marked as platform-only or general, and a link at the end of each section.
2. Add a row above and a row in `design-tools.md` in the same PR.
