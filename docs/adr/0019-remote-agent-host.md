---
status: accepted
date: 2026-11-09
decision_makers: [Project Owner]
consulted: [architect, product-owner]
source: PO in chat 2026-11-09; https://herdr.dev/agent-guide.md; https://code.claude.com/docs/en/remote-control; PO's local example config `~/Desktop/tf-config/` (not in the repo)
supersedes: []
---
# 0019. Agent host: the PO's MacBook, herdr for monitoring, Tailscale for access, a VPS as the alternative

Builds on [ADR-0002](0002-github-platform.md) and [ADR-0007](0007-full-automation-github-source-of-truth.md) (GitHub is where work goes in) and on `docs/setup.md` step 2 (Remote Control). Steps for the human are in [`docs/setup.md`](../setup.md#agent-host-and-phone-control).

Amended by [ADR-0020](0020-night-mode-on-the-vps.md) (2026-11-10): unattended night sessions run on the VPS; day sessions stay on the MacBook.

## Context
The PO runs the factory from a phone. Three things were not decided:
- which machine runs the agents;
- how the PO sees, from the phone, which agent is working, blocked or done;
- how the phone reaches that machine safely.

Tasks already go in as GitHub issues and board items. A long-running `claude --agent product-owner` session with Remote Control picks them up, and the PO answers and approves in the Claude mobile app. Remote Control only works while the `claude` process on the host keeps running and the host stays awake. The docs say: "your computer has to stay on and the `claude` process has to keep running", and on a remote machine, start `claude` "inside `tmux` or `screen`".

### Can Remote Control start a new session from the phone? (checked 2026-11-09)
Yes, but only in **server mode**, and only on a host where a `claude` process is already running ([Remote Control docs](https://code.claude.com/docs/en/remote-control)).
- `claude remote-control` (server mode) waits for connections. It can host up to 32 sessions (`--capacity`). The docs mention "any session you start yourself from claude.ai/code or the Claude app". With `--spawn worktree`, each new session gets its own git worktree.
- `claude --remote-control` and `/remote-control` (interactive) give one remote session per process. The phone can continue that session but cannot start another.
- Nothing can start Claude Code on a host where no `claude` process runs. That needs SSH or a tool on the host.
- Server mode does not pass most global flags to the sessions it creates; it refuses to start and names the flag. Whether `--agent product-owner` can reach server-mode sessions was not confirmed. For now, server-mode sessions are plain sessions, not `product-owner`.
- The `claude` process survives sleep and network loss in interactive mode ("reconnects automatically when your machine comes back online"). Server mode exits after about 10 minutes without network.

## Options considered
- **A) Remote Control and GitHub only.** This is what we have now. The phone sees a session only through the Claude app, and nothing keeps the process alive when a terminal closes. The PO has no overview of all agents.
- **B) herdr on the host** ([herdr.dev](https://herdr.dev), [repo](https://github.com/ogulcancelik/herdr), Apache-2.0, v0.9.5 released 2026-10-14). herdr is a terminal workspace manager for coding agents, like tmux. A background server keeps panes alive after you detach or lose SSH. A sidebar shows each agent's state: `working`, `blocked`, `done`, `idle` or `unknown`. It runs on macOS and Linux. For remote use, SSH in and run `herdr`, or run `herdr --remote <host>` from a machine that has herdr. `herdr integration install claude` adds session restore. It writes `~/.claude/hooks/herdr-agent-state.sh` and a `SessionStart` hook into the user's `~/.claude/settings.json`, not into the project. `herdr integration uninstall claude` removes both.
- **C) Cezar** ([repo](https://github.com/open-mercato/cezar), MIT). A web cockpit you can use from a phone, with a task queue, a git worktree per task, and an "Autonomous" mode that never stops to ask.
- **D) Private VPS** instead of the MacBook. The PO's example is a Terraform config for a Hetzner `cax21` ARM server with Fedora 44. Its firewall blocks all inbound traffic, and access is only over Tailscale SSH (`tag:priv`, reachable by `group:admins`). It has three users: `root`; an admin user with limited sudo; and `claude`, with no sudo, writing only to `/home/claude/projects`. It installs tmux with a `tm <project>` helper. Tokens live in the macOS Keychain and are managed by the Makefile.

## Decision
- **Main agent host: the PO's MacBook.** The PO controls it from a phone:
  - tasks go in as GitHub issues and board items (ADR-0002, ADR-0007);
  - a long-running `claude --agent product-owner` session with Remote Control picks them up;
  - live sessions and approvals happen in the Claude mobile app.
- **Monitoring: herdr (B).** `product-owner` and any other long-running Claude Code session run inside herdr panes. The PO checks their state in the herdr sidebar over SSH.
- **Access: Tailscale.** No port is open to the internet. The phone reaches the MacBook through an SSH app (for example Termius or Blink) over the tailnet.
- **The MacBook must not sleep** while it is the host. Lid-closed operation needs power plus an external display, or a sleep override (`docs/setup.md`).
- **Alternative host: a private VPS (D)**, for example for backend-only work. Use the PO's `tf-config` as the example. herdr runs there too, in place of tmux or alongside it. The VPS has no iOS simulator, and the mobile QA in `docs/research/2026-11-04-qa-agent-draft.md` (iOS simulator, Maestro) needs macOS. So work that needs mobile QA stays on the MacBook.
- **The `tf-config` stays local.** It belongs to the PO and stays on their machine. It holds another person's defaults (admin user name, e-mail). It is not copied into this repo, and those values are not published.
- **Starting new sessions from the phone:** use server mode (`claude remote-control`) only for ad-hoc sessions outside the issue flow. New product work still goes in as an issue, so it passes through the intent → spec → plan chain (ADR-0003).

## Rejected alternatives
- **A) Remote Control and GitHub only.** It gives no view of all agents, and nothing keeps sessions alive. herdr adds both and does not change the process.
- **C) Cezar.** It would be a second orchestrator next to `product-owner` and the board. Tasks from its queue could skip intent → spec → plan (ADR-0003), and its Autonomous mode runs without stopping for product calls. Re-check it only if starting brand-new sessions from the phone stays painful.
- **D) VPS as the main host.** It has no macOS, so no iOS simulator and no Maestro. It also costs money and has to be rebuilt by hand. It stays the alternative for backend work.
- **tmux alone (instead of herdr).** It keeps sessions alive but does not show agent state. herdr does both. tmux stays fine on the VPS.

## Consequences
- Nothing in `.claude/**`, `CLAUDE.md` or `REVIEW.md` changes. Everything is set up per machine and per person, so no maintenance run is needed (ADR-0012). `herdr integration install claude` writes only to the user's `~/.claude/`.
- The PO has a new manual setup: Tailscale, no-sleep settings, herdr, and an SSH app (`docs/setup.md`). The VPS also needs manual steps after every rebuild: Claude Code install and login as `claude`, `gh auth login`, cloning the projects.
- `tailscale_acl` in the VPS config replaces the whole tailnet policy. The PO copies any existing rules into `grants.tf` before `make apply`.
- When the MacBook sleeps, reboots or loses power, agent work stops. Interactive Remote Control sessions reconnect when it wakes. herdr's Claude integration adds session restore; we have not tested it after a reboot. Anything not committed to disk or GitHub is lost, which the "state lives on disk" rule already covers.
- herdr is young: the repo was created in March 2026 and is at v0.9.x. If an update breaks it, the fallback is tmux and Remote Control alone. Nothing in the factory depends on herdr.
- `docs/sources.md` lists herdr, Tailscale and the `tf-config` example, and records the Cezar re-read.
