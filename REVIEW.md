# Review guide

Used by the `reviewer` agent before the PR and by the built-in `/code-review` at PR time. Review the diff against `specs/<slug>/spec.md` and `specs/<slug>/plan.md`.

## Passes

1. **Bugs**: crashes, wrong results, race conditions, unhandled errors and not-found paths, off-by-one, truthy/falsy traps. Moved code counts as new code.
2. **Security**: secrets in code or logs, injection, missing input validation at trust boundaries, auth and permission checks, unsafe defaults.
3. **Compliance with spec and plan**: every `AC-n` covered, the change matches `plan.md` (or `plan.md` was updated in the same commit), no scope creep, tests are real (they go RED without the change). Each of these is P2 (ADR-0018):
   - The diff changes a test named in a tester finding in a way `coder.md` rule 4 forbids (skip, looser assertion, unrequested baseline update, wider selector, retry or sleep).
   - An e2e test for an AC that changes stored data asserts only the UI.
   - A test breaks `e2e-tests` rule 11 (duplicate, framework behaviour, untraceable to `spec.md`), or an e2e row the plan should have made `check`. The fix is to delete or merge the test, never to add one.

## Severity

- **P1 — Bugs and runtime impact**: crashes, data loss, race conditions, security. Blocks.
- **P2 — Architecture and design**: structure, spec or plan violations, missing tests for an `AC-n`. Blocks.
- **P3 — Code quality**: naming, consistency, small performance suggestions. Non-blocking.
- **P4 — Minor observations**: nits, positive notes. Non-blocking.

Every finding cites `file:line`, says why it matters, and gives a fix direction.

## Cause keys (ADR-0014)

Every reviewer `must_fix` item, every verifier `NOT MET` or `CANNOT VERIFY` row, and every must-fix PR comment handled by `/address-pr-comments` carries `cause: <kind>:<key>`, so the retro can count repeats:

- `test:<file>::<name>`: a named test is missing, weak or failing.
- `ac:<AC-n>`: the behaviour misses an acceptance criterion.
- `rule:<pass or file>`: a `REVIEW.md` pass (`bugs`, `security`, `compliance`) or a rule file was broken.
- `plan:<task>`: the change departs from a `plan.md` task.
- `other:<short-slug>`: none of the above. Reuse an existing slug when the cause is the same.
- `score:<check>`: a run-scoring check came out `partial` or `non_compliant` (`product-owner.md`, Run scoring). Written by the scoring pass only, never by a reviewer or verifier.

## Rules

- Behavioural changes are questions, not accusations: "was this intentional?" Many are deliberate.
- Don't invent a P1/P2 to look thorough. An empty tier is omitted, not filled.
- At most 5 P4 nits per review.
- Stale facts are a finding: if the diff makes something in `CLAUDE.md` or `docs/adr/` untrue, flag it (P2).
- A diff that changes a file in `scripts/` or `.claude/hooks/` must come with `./scripts/tests/run.sh` output that ends in "all ok", and with a test for the changed behaviour (P2). A diff that changes another file in `.claude/`, `CLAUDE.md` or `REVIEW.md` must come with that output too (the stack-word check, RP-030).
- Never run `gh pr review --approve`. The review reports findings; the merge gate (`./scripts/merge-gate`) decides the merge, not the review (ADR-0021).
