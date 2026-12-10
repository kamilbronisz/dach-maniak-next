---
name: e2e-tests
description: Use when a plan task has an `e2e` row in `plan.md` `## Verification`, or when fixing a tester `MISSING_TEST` / `WEAK_TEST` / `FLAKY` finding. How to write end-to-end tests that `./scripts/e2e` runs (ADR-0017, ADR-0018).
---

# E2E tests

1. One test proves one behaviour a user sees. Tag it `<slug>:AC-n` for every AC it proves and `area:<x>` for its area. A test that only loads a screen proves nothing: perform the interaction the AC names and assert its result.
2. Deep-link to the screen under test. Log in through an API or a seeded session, not the login UI (unless login is the AC). Tokens stay in memory, never in files.
3. Selectors: accessible role and name, then label or visible text, then test id (only when the element has no accessible name), then anything else. A control that needs a test id because it has no accessible name is an accessibility finding: say so in `notes_for_review`.
4. Wait on a condition (visible, text, request seen), never a fixed sleep. Start a network listener before the action.
5. A negative AC ("X must not happen") gets an explicit assertion that X did not happen.
6. Own your data: create uniquely named data and clean it up; never hard-coded ids. A missing precondition throws; it never skips.
7. Stub only unrelated side effects; never stub the thing under test.
8. While building, run only your tests: `./scripts/e2e --slug <slug> --ac AC-n`. Done = `--repeat 3` exits 0: a test passes the first time or it is broken. Never add retries.
9. Tests live in the stack's test folder. Specs and plans name only the tag, never the tool.
10. An AC that changes stored data gets two assertions: what the user sees, and an independent read of the stored result through the app's API (not the UI), with the session from rule 2. Compare the exact values the AC names (amounts, dates, ids), not "is visible".
11. Every assertion traces to a line in `spec.md`. No test that repeats what a `check` test or another e2e test already proves, tests framework or library behaviour, or asserts static copy or layout no AC names. Extend the existing test for the same flow rather than adding one.
