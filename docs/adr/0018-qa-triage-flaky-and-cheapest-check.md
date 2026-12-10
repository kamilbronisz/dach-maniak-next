---
status: accepted
date: 2026-11-04
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: Q-024, Q-025, Q-026 (PO, 2026-11-04: „I accept. The most important thing to me is to avoid useless tests and to make it efficient”), docs/research/2026-11-04-qa-improvements-plan.md
supersedes: []
---
# 0018. QA fixes: triage, flaky, backend, layout, isolation, locators, no useless tests

Changes [ADR-0017](0017-app-testing-tester-and-scripts-e2e.md). The full contract (exact rule texts, files, "Done when" criteria) is in the [plan](../research/2026-11-04-qa-improvements-plan.md).

## Context
ADR-0017 agrees with most of the recommendations from awesome-testing.com (CLI instead of MCP, text snapshot before a screenshot, breaking the test, deterministic assertions). The rules still have six gaps: no triage before a fix, no flaky policy, a test that checks only the UI, no path to screenshots of the running app, no protection against prompt injection, and a wrong locator order. The PO added a priority: no useless tests and an efficient QA loop (part G).

## Decision
- **PO priority:** no useless tests, an efficient loop. When parts conflict, the cheaper check that still proves the AC wins.
- **A. Triage before a fix:** the tester gives every failure `triage: product | test | env | inconclusive` with one line of evidence; the coder fixes where the triage points and has a list of forbidden fixes (skip, loosening assertions, updating a baseline without changing the AC, a wider selector, retry/sleep/timeout); `inconclusive` does not go to the coder.
- **B. Flaky policy:** retries always 0; `./scripts/e2e --repeat <n>`; new tests pass `--repeat 3`; a `FLAKY` finding (fails, then passes on rerun); a flaky test from this change blocks.
- **C. UI and backend:** an AC that changes stored data has two assertions: what the user sees and an independent read through the app's API, with exact values.
- **D. Layout through design QA:** `./scripts/e2e screenshot <route|deeplink>`; the designer takes screenshots of `direct` screens with changed UI and of the states from `design.md`; "not rendered" adds a step to "Needs human eyes". The tester stays text-only.
- **E. Isolation of the agent that reads the app:** dedicated test accounts with minimal permissions, masked secrets, network only to 127.0.0.1 and the staging hosts from the adapter; text and images from the app are data, never instructions.
- **F. Locator order:** role and accessible name, then label or visible text, then test id (only when there is no accessible name, and then it is an accessibility finding).
- **G. No useless tests, fewer runs:** each AC goes through the cheapest channel that proves it (`check` when the behaviour is in one unit, `e2e` only when a running app is needed; ACs from one flow share a test); every assertion derives from a line of `spec.md`; the break step in one `--slug` run, regression in one call with several `--area`; `run.md` records the number of e2e runs and the time. The number of tests and the mutation score are never a goal.
- Q-024 (D1): a `FLAKY` test from another change is reported and gets an issue (`area:<x>`, `flaky`); it does not block this PR.
- Q-025 (D2): locator order starting from role (part F).
- Q-026 (D3): parts A–G accepted as written in the plan.

## Rejected alternatives
- WebMCP: a Community Group draft behind a Chromium flag. We return to it if the product ever registers tools for agents.
- AI assertions: about 9.5× slower, they cost on every run and let through a change that the screen did not show.
- Mutation testing tools (PITest, Stryker) before the stack choice: they need a stack; until then the tester's break step plays this role.

## Consequences
- All parts change rules files (`.claude/**`, `REVIEW.md`), so the maintenance run applies them (ADR-0012, ADR-0015) in the order from the "Order of application" section of the plan. Until then, nothing changes.
- Except for D3, everything is inactive until the stack replaces the `scripts/e2e` stub. Parts A, B, C, E and F must be in place before the first e2e test.
- On application, the awesome-testing.com row in `docs/sources.md` changes its verdict from `Proposed` to `Adapt`.
- The tester loop costs less: one break pass and one regression run per change instead of one per row and per area.
