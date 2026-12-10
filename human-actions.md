# Human actions

Agents write here when something needs a human: missing permissions, accounts, secrets, or settings an agent may not change on itself. Do these as they come in. When one is done, change `[ ]` to `[x]` and move it to **Done**.

An HA that changes rule files (`.claude/**`, `CLAUDE.md`, `REVIEW.md`) runs as a maintenance run (ADR-0012): you `touch .claude/.maintenance`, the agent makes the edits and you approve each one. The marker counts for 2 hours after the touch, so there is nothing to remove afterwards.

## Open

### [ ] HA-013: Protect `main` on GitHub (optional)
- **Optional since 2026-11-17** ([Q-043](docs/architecture/questions.md)): GitHub Pro is optional, also for night mode; HA-026 replaces this as the night precondition. Do it only if you buy Pro.
- **Waits on:** [Q-032](docs/architecture/questions.md) (GitHub Pro or a public repo). On 2026-11-10 the rulesets API answered 403 "Upgrade to GitHub Pro or make this repository public", so this cannot be done on the current plan. The PO decided `main` is always protected ([ADR-0020](docs/adr/0020-night-mode-on-the-vps.md)); night mode cannot start before this is done.
- **Goal:** the server refuses a push to `main`, a force push and branch deletion even if a local hook misses one (the security review on 2026-10-28 recommended this). The hooks stop being the only control.
- **Change:** after Q-032 is answered and done, in GitHub → repo Settings → Rules → Rulesets → New branch ruleset: target `main`, turn on "Restrict deletions", "Block force pushes" and "Require a pull request before merging". Approvals: 0 while agents push as you; 1 once agents use their own bot account (HA-019), so a bot PR cannot merge without your approval. Leave yourself and the bot out of the bypass list. Or tell the agent "set up HA-013" and confirm its `gh api` call.
- **Done when:** `gh api repos/kamilbronisz/software-factory-template/rulesets` lists the ruleset, and a test push to `main` from an agent is refused by the server.

### [ ] HA-016: Add Status options `Ready` and `Blocked` to the board
- **Goal:** `product-owner` moves an issue with an open blocker to `Blocked` and back to `Ready` once every blocker closes (ADR-0015, item A). The agent could not read the board's Status options on 2026-10-31 (`gh project field-list` failed with a TLS error in the sandbox), and HA-012 lists only Inbox, Review and Done.
- **Change:** on https://github.com/users/kamilbronisz/projects/5 → Settings → Status field, add the options `Ready` and `Blocked` (exactly these names) if they are missing.
- **Done when:** `gh project field-list 5 --owner "@me" --format json` shows `Ready` and `Blocked` among the Status options.

### [ ] HA-017: Add the pinned sloplint files to `design-craft`
- **Goal:** the designer's design QA (design-craft §9, ADR-0015 item G) can run `sloplint`. `docs/design-tools.md` and the allow rule in `.claude/settings.json` already point at `.claude/skills/design-craft/sloplint/`, but the folder is missing. The sandbox blocks agents from writing `.claude/skills`, and the auto-mode classifier blocks agents from running downloaded code.
- **Change:** with a fresh maintenance marker, run in the repo root (hallmark commit `4f6a46c6dc325d40ab268c93e25c7b96676ebccd`, MIT; an agent read both files on 2026-11-04: no network calls; they write only `.hallmark/`, which is gitignored; `--render` runs `npm root -g` and needs `puppeteer-core`):
  `d=.claude/skills/design-craft/sloplint; b=https://raw.githubusercontent.com/nutlope/hallmark/4f6a46c6dc325d40ab268c93e25c7b96676ebccd; mkdir -p $d && curl -sSf -o $d/sloplint.mjs $b/skills/hallmark/scripts/sloplint.mjs && curl -sSf -o $d/sloplint-render.mjs $b/skills/hallmark/scripts/sloplint-render.mjs && curl -sSf -o $d/LICENSE $b/LICENSE && shasum -a 256 $d/*`
  Then tell the agent "HA-017 done" so it commits the folder.
- **Done when:** `shasum -a 256` prints `530b8d5a5ad0bb19b3e06a74600523bef3f3397de47e43de045e7862d73ca11e` (`sloplint.mjs`), `3af79afa100a9804f248ade24d5128cea4fde1ef6d1a279f1dd935bfe6dc41cd` (`sloplint-render.mjs`), `06088a8b94598626f27612dea42300154bf7be967c85d9d3eee4490cb056af7d` (`LICENSE`), and `node .claude/skills/design-craft/sloplint/sloplint.mjs <some .html> --scope app --json` prints JSON.

### [ ] HA-018: Prepare the VPS for night sessions
- **Goal:** night sessions run on the VPS, unattended, as the `claude` user ([ADR-0020](docs/adr/0020-night-mode-on-the-vps.md), Decision 2). Not needed for day work.
- **Change:** build the VPS as in `docs/setup.md` → "VPS (alternative, backend work)", then as `claude`:
  1. install Claude Code and log in with your subscription (`claude`, then `/login`; or `claude setup-token` and put the token in `CLAUDE_CODE_OAUTH_TOKEN` in `claude`'s shell profile);
  2. install the sandbox's Linux dependencies (bubblewrap and socat; check the current list in the Claude Code sandboxing docs);
  3. install herdr and run `herdr integration install claude`;
  4. clone this repo into `/home/claude/projects/`;
  5. do **not** log `gh` in with your own account; HA-019 gives the VPS its own identity.
  A VPS does not sleep; after a reboot, start the night session again (herdr session restore is untested, ADR-0019).
- **Done when:** as `claude` on the VPS, `claude --version` prints a version, `claude -p "say ok"` prints `ok` without a login prompt, `herdr --version` prints a version, and `git -C /home/claude/projects/<repo> status` works.

### [ ] HA-019: Give the agents their own GitHub identity
- **Goal:** agents on the VPS never hold your own token, so GitHub itself can tell them apart from you, and a ruleset can require your approval before a merge ([ADR-0020](docs/adr/0020-night-mode-on-the-vps.md), Decision 6b).
- **Change:** one of:
  - **A bot account (recommended):** create a second GitHub account (GitHub allows one free machine account per person), add it to this repo as a collaborator with the **Write** role (not Admin), and share board #5 with it as a writer. On the VPS as `claude`, run `gh auth login` as the bot.
  - **A fine-grained token on your account:** limited to this one repo, with Contents, Pull requests and Issues **Read and write**, Metadata read, no Administration, no Workflows. Simpler, but PRs then show you as the author, so a ruleset cannot require "someone else's" approval, and whether it reaches the board is not yet tested (ADR-0020, E7).
  Either way, no `workflow` permission, so agents cannot change `.github/workflows/`.
- **Done when:** on the VPS, `gh api user --jq .login` prints the bot's login (or the token's owner), `gh auth status` shows no other account, and `gh api repos/kamilbronisz/software-factory-template --jq .permissions.admin` prints `false`.

### [ ] HA-020: Lock bypass mode on the VPS and install the night settings file
- **Goal:** on the VPS nobody, including an agent, can start Claude Code in bypass mode, and night sessions get settings that deny instead of asking ([ADR-0020](docs/adr/0020-night-mode-on-the-vps.md), Decisions 4 and 6a). The `claude` user has no sudo, so it cannot change either file.
- **Change:** as the admin user with sudo:
  1. create `/etc/claude-code/managed-settings.json` (check the Linux path in the Claude Code managed-settings docs) with `{ "permissions": { "disableBypassPermissionsMode": "disable" } }`;
  2. create the night settings file outside the repo, for example `/etc/claude-code/night-settings.json`, owned by root and readable by `claude`, with at least `permissions.denyInsteadOfPrompting: true`, the 7 `ask` rules of `.claude/settings.json` repeated as `deny` rules (6 once RP-031 is applied: `gh pr merge` is then an `allow` rule judged by the `merge-gate` hook, ADR-0021), `sandbox.allowUnsandboxedCommands: false`, `sandbox.failIfUnavailable: true`, and `env.FACTORY_NIGHT: "1"`. An agent drafts the exact content after experiments E1, E5 and E11; you review it before saving.
- **Done when:** as `claude`, `claude --dangerously-skip-permissions -p "say ok"` is refused, `test -w /etc/claude-code/night-settings.json` fails, and `/status` in a session started with `--settings /etc/claude-code/night-settings.json` lists that file among the setting sources.

### [ ] HA-021: Give the `Retro` workflow its token (RP-007)
- **Hold (PO, 2026-11-12):** do not set the secret yet. Review round 3 of maintenance run 2 found that the workflow's agent can stretch allowed commands (`git grep -O`, `git fetch --upload-pack`) into any command and push `main` with the job's token (R7). Do this only after `main` is protected on the server (HA-013) or the workflow is split so the model step has a read-only token (issue #39). Until then the workflow does nothing.
- **Goal:** the `Retro` workflow (`.github/workflows/retro.yml`, RP-007) can start Claude Code on the Claude subscription when a PR is merged. It uses the same repo secret as `.github/workflows/claude.yml`.
- **Change:** in your own terminal run `claude setup-token` and copy the token it prints. Then run `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo kamilbronisz/software-factory-template` and paste it when asked (or add it under Settings, Secrets and variables, Actions). If the secret already exists because `claude.yml` works, there is nothing to do.
- **Done when:** `gh secret list --repo kamilbronisz/software-factory-template` prints a line that starts with `CLAUDE_CODE_OAUTH_TOKEN`.

### [ ] HA-024: Make GitHub require CI on `develop` and refuse force pushes and deletion (optional)
- **Optional since 2026-11-17** ([Q-043](docs/architecture/questions.md)): do it only if you buy Pro.
- **Waits on:** GitHub Pro ([Q-032](docs/architecture/questions.md) A, postponed for day work by Q-040 A). On GitHub Free, rulesets and branch protection are not enforced on a private repo (ADR-0020 Decision 3). Day merges by agents start before this is done: [Q-041](docs/architecture/questions.md) A (PO, 2026-11-17). Night mode needs it anyway.
- **Goal:** GitHub itself refuses a merge into `develop` whose CI is not green, and refuses a force push to `develop` or deleting it, even if a local hook misses one ([ADR-0021](docs/adr/0021-agents-merge-feature-prs-into-develop.md), Decision 9).
- **Change:** after HA-025 (the check must have run once before GitHub lets you pick it), go to GitHub → repo Settings → Rules → Rulesets → New branch ruleset. Target `develop`, then turn on:
  - "Restrict deletions";
  - "Block force pushes";
  - "Require a pull request before merging", with **0** required approvals (agents merge, and a bot cannot approve its own PR; the approval rule of HA-013 stays on `main` only);
  - "Require status checks to pass", with the check `check` from HA-025 and "Require branches to be up to date before merging".
  Leave the bypass list empty. Or tell the agent "set up HA-024" and confirm its `gh api` call.
- **Done when:** `gh api repos/kamilbronisz/software-factory-template/rules/branches/develop` lists `deletion`, `non_fast_forward`, `pull_request` and `required_status_checks` with the context `check`, and the ruleset page shows no "not enforced" notice.

### [ ] HA-026: Alert on writes to `main` and keep a nightly mirror of the repo
- **Goal:** without GitHub Pro nothing on GitHub's side refuses a push to `main`, a force push or a branch deletion ([Q-043](docs/architecture/questions.md), [ADR-0020](docs/adr/0020-night-mode-on-the-vps.md) Decision 3, amended 2026-11-17). You learn about one the same morning, and nothing is lost. Precondition for the first night.
- **Change:**
  1. An agent writes `.github/workflows/guard-alert.yml` on a `chore/` branch: on `push` to `main` whose actor is not you, and on any push with `forced: true`, and on `delete` of a branch, it opens an issue labelled `needs-po-decision` naming the actor, the branch, the before and after SHAs and how to restore (`git push origin <before-sha>:refs/heads/<branch>` from a clone). `permissions: issues: write, contents: read`, no other secrets. `.github/**` is a protected path, so you mark that PR ready and merge it.
  2. A nightly mirror: on the MacBook or the VPS, a folder outside the working copy made once with `git clone --mirror`, and a cron job that runs `git fetch origin '+refs/heads/*:refs/heads/*'` in it every night, without `--prune`, so a branch deleted on GitHub stays in the mirror. The agent writes the script; you install the cron line.
- **Done when:** a test force push to a throwaway branch opens one alert issue (then close it and delete the branch), and the mirror's newest ref is from last night.

## Done

### [x] HA-028 (cancelled 2026-12-05: the PO dropped the trial, ADR-0022 withdrawn): Turn on Claude Code Review for this repo only: on request, Standard level, with a spend limit
- **Goal:** the three-PR trial of Claude Code Review next to our `reviewer` can start ([ADR-0022](docs/adr/0022-claude-code-review-trial.md)). Only you can do this, as an Owner of your Claude organization. The trial also needs RP-033 applied before the first `@claude review`. Turning Code Review on in Manual mode starts no review by itself.
- **Change:**
  1. **Confirm your plan.** On claude.ai, Organization settings shows your plan. It must be **Team** or **Enterprise**, and you must be an **Owner**. If it is neither (for example Pro or Max), stop here and tell the agent "HA-028: no Team or Enterprise plan". The trial is then cancelled (ADR-0022, Decision 1), and this HA moves to Done as cancelled.
  2. **Turn it on and install the GitHub App.** Go to [Organization settings > Claude Ship](https://claude.ai/admin-settings/claude-code#code-review) and turn on the switch under **Review**, then **Turn on**.
     - If **Connect GitHub** opens, click **Connect** and authorize.
     - In **Add a repository**, if `kamilbronisz/software-factory-template` is not listed, click **Install GitHub App**, pick your account `kamilbronisz`, choose **Only select repositories**, select only this repo, and approve. If the App is already installed (for `.github/workflows/claude.yml`), leave its other repos as they are. Click **Finish connecting GitHub** if it shows.
     - If this repo still cannot be added (the docs speak of a GitHub organization, and this repo belongs to a personal account), stop and tell the agent "HA-028: repo cannot be added". The trial is cancelled the same way.
  3. **Choose only this repo.** Select only `kamilbronisz/software-factory-template` and add it. In **Choose what Claude does on these repositories**, keep **Code review** selected, **clear Steward**, then click **Turn on**.
  4. **Set it to run on request, right away.** A new repo starts at "After every push". On the repo's row click **Edit**:
     - **Review runs:** **Manual (@claude review)**;
     - **Review level:** **Standard**;
     - leave **Show tips on pull requests** on, because its tip comment is the check in "Done when".
     Do not cover your whole GitHub account, and do not add a Claude Approvals policy file.
  5. **Set a monthly spend limit.** On [claude.ai/admin-settings/usage](https://claude.ai/admin-settings/usage), set the monthly limit for the **Claude Code Review** service to **20 USD** (`task_cost_limit_usd`), or to the amount you choose in [Q-044](docs/architecture/questions.md). Also check the organization spend limit and the usage-credit balance: either one running out skips reviews.
  6. Tell the agent "HA-028 done", with your plan and the limit you set.
- **Done when:**
  - the Claude Ship page lists only `software-factory-template`, with Code review **Manual**, level **Standard**, and Steward off;
  - the usage page shows the Claude Code Review limit you set;
  - the next PR opened in this repo gets the Claude App's tip comment on how to request a review, and no `Claude Code Review` check run (`gh pr checks <n>` does not list it). That shows the App reaches the repo and nothing runs without a request, at no cost.

### [x] HA-027: Remove the global `deny` rule on the merge command, so the gated merge can run
- 2026-11-17, done by the PO: the line is gone from `~/.claude/settings.json` (`permissions.deny` keeps `git push*`, `git remote*`, `gh repo delete*`). Checked: the agent's gated merge of #52 ran (3d36eef, `Merge-gate:` trailer); the scoreboard reads `merges: 1 by agents, 18 by the PO; reverted agent merges: 0`. On the first try after the change the gate refused once on `up to date` (its `git fetch` of `develop` timed out; the condition fails closed); the unchanged retry passed. Note for agents: the Done-when `grep` below names the merge command, so the `merge-gate` hook refuses it in an agent's shell; read the file instead.
- **Goal:** agents merge into `develop` once `./scripts/merge-gate` passes ([ADR-0021](docs/adr/0021-agents-merge-feature-prs-into-develop.md), RP-031, live since #50). On 2026-11-17 the first gated merge (#52, all 16 conditions `ok`) was denied: your `~/.claude/settings.json` lists `"Bash(gh pr merge*)"` under `permissions.deny`. A deny rule in any settings file wins over this repo's `allow` rule, so no agent merge can ever run. HA-023 changed your global `CLAUDE.md` and `block-remote-git.sh` but missed this line.
- **Change:** in `~/.claude/settings.json`, `permissions.deny`, delete the line `"Bash(gh pr merge*)",`. Keep `"Bash(git push*)"` and the rest. Nothing else opens up:
  - in every other repo, `~/.claude/hooks/block-remote-git.sh` still blocks every merge (HA-023);
  - in this repo, that hook lets only `gh pr merge <n> --squash --delete-branch --match-head-commit <sha>` through, and the repo's `merge-gate.sh` hook runs the gate and refuses anything else.
  An `ask` rule instead of deleting it does not work: in auto mode the ask on a merge was turned into a deny (#49, 2026-11-17).
- **Done when:** `grep -c 'gh pr merge' ~/.claude/settings.json` prints 0, and the agent's gated merge of #52 succeeds.

### [x] HA-025: Add a CI workflow that runs the check on every PR into `develop`
- 2026-11-17: `.github/workflows/check.yml` landed with #49 (ab5e5d9), merged by the PO. One job `check`, `contents: read`, full history, on PRs into `develop` and pushes to `develop`; it runs `./scripts/check`, then `./scripts/tests/run.sh`. The PO pushed the branch from the session, so the `workflow` scope was not an issue.
- Done when, checked: `gh pr checks 50` listed `check` passing in 1m7s on ubuntu-latest (768 tests: the self-test also runs on Linux); #49 passed it too. A retargeted stacked PR gets no run until its next push (ADR-0021, E4).

### [x] HA-023: Let agents merge into `develop` in this repo (your global rule and hook)
- 2026-11-17, done by the agent at the PO's request (the PO paused `protect-infra.sh` for the edit): the "Single exception" paragraph of `~/.claude/CLAUDE.md` now allows `gh pr merge <n> --squash --delete-branch --match-head-commit <sha>` for a PR into `develop`. `~/.claude/hooks/block-remote-git.sh` lets exactly that form through from inside this repo, and blocks it with `--admin`, `--auto`, `--merge`/`-m`, `--rebase`/`-r`, `-R`/`--repo`, a `GH_REPO`/`GH_HOST` override, `cd`/`-C`/`--git-dir`, or inside `bash -c`/`eval`. Every other repo stays fully blocked.
- Checked with a 39-case table against the installed hook (39/39; the old hook fails the 5 new cases); the three "Done when" commands give allow, block, block. Not run live: the merge would still meet this repo's `ask` rule for `gh pr merge *`, which stays until RP-031 moves it to `allow` behind the `merge-gate` hook.

### [x] HA-022: Stop the global push hook from blocking commands that only mention a merge
- 2026-11-17, done with HA-023: the hook counts a push, a merge or a remote change only in command position (line start, or after `;`, `&`, `|`, `(`, `$(` or a backtick, with `env`/`command`/`sudo`/`xargs` prefixes), after dropping quoted text. When the command runs a shell, `eval` or an interpreter (`python3`, `node`, `perl`), nothing is dropped and a match anywhere counts, as before.
- Checked live in this session: `grep -c 'pr merge' ~/.claude/hooks/block-remote-git.sh` and a `git commit` whose message names a merge and a push both ran. The plain merge call is still blocked (table).

### [x] HA-015: Stop `gh api --hostname` from leaving GitHub
- 2026-11-04, maintenance run: since HA-014, `gh` runs outside the sandbox and its GitHub-only network allowlist, and `gh-guard.sh` skipped `--hostname` unchecked, so a read could reach any host with no prompt (found by the security-guidance review of 8f238f9). `gh-guard.sh` now asks the PO on `--hostname` / `--hostname=*`; three new cases in `test-hooks.sh`, 124/124 ok.
- Not covered: typed commands that take `-R HOST/OWNER/REPO` (e.g. `gh issue view -R other.host/o/r`, allowed by `settings.json`) can still reach another host. Only the path leaks, no request body.

### [x] HA-014: Let `gh` run outside the sandbox
- 2026-11-04: the PO changed `sandbox.excludedCommands` in `.claude/settings.json` from `"gh"` to `"gh *"`. Checked with plain commands and no sandbox bypass: `gh auth status` shows `✓ Logged in to github.com account kamilbronisz (keyring)`, and `gh api user --jq .login` prints `kamilbronisz`.
- Note for agents: the whole command must match `gh *`. `gh … 2>&1; echo $?` or `cd x && gh …` still runs sandboxed and fails with `x509: OSStatus -26276`, so call `gh` on its own.

### [x] HA-001, HA-002, HA-003, HA-004, HA-005, HA-008, HA-010, HA-011: GitHub automation and rule guard
- 2026-10-28, maintenance run with the PO approving each edit:
  - HA-001: `settings.json`: `defaultMode` removed; `ask` holds only merge and repo create; GitHub writes are in `allow`; repo delete and DELETE API calls are denied; `gh` is excluded from the sandbox.
  - HA-002: `push-guard.sh` lets a named feature branch through and asks for main/master/HEAD, force, delete, `--all`, no branch named, and several pushes in one command.
  - HA-003: rule texts in `CLAUDE.md` and the skills; the commit rule is in `CLAUDE.md`.
  - HA-004 and HA-008: product-owner `tools:` gained `Bash, Skill`.
  - HA-010: `enabledPlugins` set.
  - HA-011: `protect-infra.sh` registered.
  - HA-005, scoped to this repo only: the `PUSH_ALLOWED_REPOS` exception in `~/.claude/hooks/block-remote-git.sh`, and the exception in `~/.claude/CLAUDE.md`. Every other repo is still fully blocked.
- Checks: `bash .claude/hooks/test-hooks.sh` gives 72/72 ok, `jq` passes, and every HA's grep check passes.
- Left to confirm in a fresh session: `gh auth status` without a sandbox bypass, `/plugin` showing the private plugins as disabled, and the first feature-branch push.

### [x] HA-012: Turn on the board's view and automations
- 2026-10-28, PO in the UI: view "AD Board" (Board, by Status); workflows on: auto-add (`is:issue,pr is:open`), item added → Inbox, item closed / PR merged → Done, PR linked → Review, auto-close. Checked with test issue #1: Inbox after ~10 s, Done on close. Untitled projects #1–#4 deleted.

### [x] HA-006: Connect the GitHub Project
- 2026-10-28: PO added the `project` scope; the orchestrator created "Agent Development Board" (#5, linked to the repo), Status per ADR-0002, Priority P0–P3, Effort XS–L, labels `needs-po-decision`, `area:docs`, `area:factory`; `board: 5`, `channel: github`. UI-only steps are HA-012.

### [x] HA-009: Remove the Task 6 dry-run worktree and branches
- 2026-10-27, done by the orchestrator (local git only): worktree and `feat/hello` removed; `git worktree list` shows only `main`.

### [x] HA-007: Answer the open questions
- 2026-10-27, PO: "go with recommended setup". Answers: 6B 7A 8C 9A 10B 11B. ADR-0008 to ADR-0012 written, ADR-0006 accepted.
