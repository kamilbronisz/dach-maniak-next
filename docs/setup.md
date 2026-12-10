# Setup

Everything the repo cannot configure for you. Project `.claude/settings.json` cannot enable auto mode or Remote Control. Those go into your own `~/.claude/settings.json` (see `docs/research/2026-10-27-software-factory-template.md`, D1).

## Per person, once

1. **Fewer permission prompts:** add to `~/.claude/settings.json`:
   ```json
   { "permissions": { "defaultMode": "auto" } }
   ```
   The repo's `deny`/`ask` rules and hooks still apply on top. For example, every `git push` asks.
2. **Phone control:** add `"remoteControlAtStartup": true` to `~/.claude/settings.json` (or run `/rc` in a session). In the Claude mobile app, turn on the push notification "Push when actions required".
3. **GitHub:** run `gh auth login`, then `gh auth refresh -s project` (board access). In a Claude Code session, run `/install-github-app` to enable `@claude` in issues and PRs.
4. **pstack:** declared by the project. Trust the folder when Claude Code asks, then run `/pstack:setup-pstack`. Check that it is actually installed: the `/plugin` list must show `pstack@cursor-plugins` (it was not on the factory owner's machine as of 2026-10-27).

## GitHub, once per repo (needs the PO's confirmation: these write to GitHub)

1. **Labels:** create `needs-po-decision` (questions waiting for the PO when `channel: github`).
2. **Board:** a GitHub Project with a `Status` field: Inbox / Needs PO / Ready / In progress / Review / Done.
3. **CODEOWNERS:** `.github/CODEOWNERS` names the PO and the factory owner. Replace the handles with the ones from `factory/project-owner.yaml`.
4. **`@claude`:** `.github/workflows/claude.yml` needs the `CLAUDE_CODE_OAUTH_TOKEN` repo secret (`/install-github-app` sets it).

## Agent host and phone control

Where the agents run and how the phone reaches them ([ADR-0019](adr/0019-remote-agent-host.md)). Work goes in as GitHub issues and board items. Approvals happen in the Claude mobile app (step 2 above).

### MacBook (default)

1. **Tailscale:** install Tailscale on the MacBook and on the phone, and log in to the same tailnet on both. On the MacBook, turn on **System Settings > General > Sharing > Remote Login**, for your user only. Nothing is opened to the internet.
2. **No sleep:** the host must stay awake while agents work.
   - **System Settings > Battery > Options:** turn on "Prevent automatic sleeping on power adapter when the display is off".
   - Or in a terminal: `sudo pmset -c sleep 0`. Check that `pmset -g` shows `sleep 0`.
   - **Lid closed:** this needs power plus an external display (and a keyboard or mouse), or a sleep override: `sudo pmset -a disablesleep 1` (undo it with `sudo pmset -a disablesleep 0`). Check that `pmset -g` shows `SleepDisabled 1`. Watch the heat with the lid closed.
   - A macOS update that restarts the machine stops the agents. Restart them after updates.
3. **herdr:** `curl -fsSL https://herdr.dev/install.sh | sh`, then `herdr --version`. Run `herdr integration install claude` for session restore. It adds a hook to your own `~/.claude/settings.json`, not to the project. Undo it with `herdr integration uninstall claude`.
4. **Start the orchestrator inside herdr:** run `herdr`, open a pane, `cd` to the repo, and run `claude --agent product-owner --remote-control "product-owner"`. Detach with `ctrl+b q`; the pane keeps running.
5. **Phone:** install an SSH app (for example Termius or Blink). Connect to the MacBook's tailnet name with your macOS user, then run `herdr` to see each agent's state (working, blocked, done, idle). Answer and approve in the Claude mobile app.
6. **Optional, ad-hoc sessions from the phone:** in another herdr pane, run `claude remote-control --spawn worktree`. Then you can start new sessions from the Claude app. These are plain sessions, not `product-owner`. Product work still goes in as an issue.

### VPS (alternative, backend work)

For backend-only work. A VPS has no iOS simulator, so mobile QA (iOS simulator, Maestro) stays on the MacBook.

The PO's example Terraform config is local, at `~/Desktop/tf-config/`. It is not in this repo. It builds a Hetzner `cax21` ARM server with Fedora 44. All inbound traffic is blocked, and the only way in is Tailscale SSH. The agent works as the `claude` user (no sudo, writes only to `/home/claude/projects`). See its `README.md`.

1. **Your own values first:** the config has another person's defaults. In `terraform.tfvars`, set `tailscale_admin_emails` and `admin_user` to your own values.
2. **ACL warning:** `tailscale_acl` replaces your whole tailnet policy. Before you apply, copy any rules you want to keep into `grants.tf`.
3. **Build:** `make secrets` (once; stores the Hetzner and Tailscale API tokens in the macOS Keychain), then `make init`, `make plan`, `make apply`.
4. **Check:** after about 2 minutes, `tailscale status` shows `priv-vm`, and `ssh root@priv-vm` works.
5. **By hand after every build or rebuild:**
   - as root, set the admin user's sudo password: `passwd <admin_user>`;
   - as `claude`, install Claude Code and log in, then run `gh auth login`;
   - clone the projects into `/home/claude/projects/`;
   - set up `~/.claude/settings.json` as in "Per person, once" above;
   - install herdr and run `herdr integration install claude`.
6. **Use:** from the phone, `ssh claude@priv-vm`. Login attaches to tmux (`tm <project>`). Run `herdr` there, or use it in place of tmux.
7. **Template changes** apply only on a rebuild (`terraform apply -replace=...`, see its README). Turn off delete and rebuild protection first.

## Recurring

- Every ~5 runs: run `/fewer-permission-prompts` and review its diff before accepting it (K1).

## Starting a product from this template

1. Copy the repo.
2. Delete the factory's own design history: `docs/inputs/*`, `docs/research/*`, `docs/superpowers/`, and clear `docs/architecture/questions.md` down to its headings. Keep `docs/adr/`, because those decisions define the factory.
3. Fill in `factory/project-owner.yaml`.
4. Replace the stubs in `scripts/check` and `scripts/format` with the real stack commands.
5. Once the stack is chosen, put path-scoped rules in `.claude/rules/*.md` with `paths:` frontmatter and a "Common Mistakes" section of Wrong/Right pairs.
6. Start the orchestrator: `claude --agent product-owner`.
