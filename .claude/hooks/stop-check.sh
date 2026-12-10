#!/usr/bin/env bash
# Stop and SubagentStop (coder): the session cannot finish while ./scripts/check fails because of this branch
# (machine-checkable definition of done). ./scripts/check-baseline tells a new failure from one the merge-base
# with trunk already has; only "fail pre-existing" lets the stop through. "fail new", "fail unclear" and
# anything the baseline cannot tell block, as every failure did before.
# The main session: a stop that already follows a block by this hook goes through (stop_hook_active), so the
# hook cannot loop (ADR-0020 follow-up 5).
# A subagent (the hook input has agent_type; RP-021): the tree judged is the input's cwd (a coder works in its
# own worktree), from its git top, not CLAUDE_PROJECT_DIR; that tree without an executable scripts/check
# blocks (RP-020). A coder is sent back up to 3 times for the same agent_id and may
# return on the fourth stop (coder.md Hard rule 7 allows 3 attempts); the count lives in the git directory and
# is removed when the check passes. Any other subagent keeps the one-retry rule.
# The baseline run is cut off after STOP_CHECK_BASELINE_SECONDS (default 120).
# The context-ceiling exit (RP-011) fails open: any agent can create the context-guard .hard file and stop without
# the check. It guards against drift, not against an agent that wants past it (as context-guard.sh; RP-023 S4).
root="${CLAUDE_PROJECT_DIR:-$PWD}"
input="$(cat)"
field() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }
agent="$(field .agent_type)"; agent_id="$(field .agent_id)"
nocheck=""
if [ -n "$agent" ]; then
  cwd="$(field .cwd)"
  # RP-020: the subagent's own git tree is judged, from its top (it may sit in a subdirectory). The project dir
  # stands in only when cwd is absent or not in a git tree; a tree without an executable scripts/check is
  # never swapped for another tree's check: the stop is blocked (fails closed).
  # #37 N1: without git, or from inside a .git directory, the subagent's tree cannot be found: blocked, never
  # swapped for the project dir.
  if [ -n "$cwd" ] && ! command -v git >/dev/null 2>&1; then
    nocheck="git is missing: the tree of this subagent cannot be found, so the check cannot judge it."
  elif [ -n "$cwd" ] && [ "$(git -C "$cwd" rev-parse --is-inside-git-dir 2>/dev/null)" = true ]; then
    nocheck="the working directory $cwd is inside a .git directory: cd to the work tree so the check can judge it."
  elif [ -n "$cwd" ] && top="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" && [ -n "$top" ]; then
    root="$top"
    [ -x "$root/scripts/check" ] || nocheck="no executable scripts/check in $root: restore it (git checkout <trunk> -- scripts/check, chmod +x) so the check can judge this tree."
  fi
fi
counter=""
if [ "$agent" = coder ]; then
  gd="$(cd "$root" 2>/dev/null && git rev-parse --git-dir 2>/dev/null)"
  case "$gd" in /*) ;; ?*) gd="$root/$gd" ;; esac
  [ -d "$gd" ] || gd="${TMPDIR:-/tmp}"
  counter="$gd/stop-check-$(printf '%s' "${agent_id:-coder}" | tr -c 'A-Za-z0-9_-' '_')"
elif [ "$(field .stop_hook_active)" = true ]; then
  exit 0
fi
forget() { [ -n "$counter" ] && rm -f "$counter"; }

# RP-011: at the context ceiling a fix no longer fits in this context. Once context-guard.sh has denied a call
# for this session and agent (context-guard-<session>-<agent>.hard in the git directory of the project), the stop
# goes through without the check: for a subagent at once, for the main session once docs/status.md was written
# after that denial. The next session runs the check.
cg_root="${CLAUDE_PROJECT_DIR:-$PWD}"
cg_gd="$(git -C "$cg_root" rev-parse --git-common-dir 2>/dev/null)"
case "$cg_gd" in /*) ;; ?*) cg_gd="$cg_root/$cg_gd" ;; esac
cg_sid="$(field .session_id)"
cg_hard="$cg_gd/context-guard-$(printf '%s-%s' "${cg_sid:-nosession}" "${agent_id:-main}" | tr -c 'A-Za-z0-9_-' '_').hard"
if [ -n "$cg_gd" ] && [ -f "$cg_hard" ] && { [ -n "$agent_id" ] || [ "$cg_root/docs/status.md" -nt "$cg_hard" ]; }; then
  forget
  echo "Context ceiling reached (RP-011): stopping without the check. Report the check as not run (context ceiling); the next session runs it." >&2
  exit 0
fi

# RP-020: the trunk's check judges the branch. When the branch changed the stack adapter, its own passing
# check is not enough: ./scripts/check-baseline (without --head-output) judges it with the merge-base's copy.
# Trunk and the merge-base come from scripts/lib/factory.sh, as in check-baseline: no merge-base with trunk means
# no adapter judgement (check-baseline then says pass too). The lib is read from the hook's own checkout, not from
# the branch being judged; without it the adapter counts as changed and check-baseline decides (fails closed).
lib="$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd)/scripts/lib/factory.sh"
adapter_changed() {
  [ -f "$lib" ] || return 0
  ( cd "$root" 2>/dev/null || exit 0
    . "$lib"
    mb="$(merge_base HEAD)" && [ -n "$mb" ] || exit 1
    git diff --name-only "$mb" -- scripts/check scripts/format scripts/e2e 2>/dev/null | grep -q . )
}
verdict=""; where=""; judged=no
if [ -n "$nocheck" ]; then
  verdict="no scripts/check"; judged=yes; out="$nocheck"
elif out="$(cd "$root" && ./scripts/check 2>&1)"; then
  adapter_changed || { forget; exit 0; }
  errf="$(mktemp "${TMPDIR:-/tmp}/stop-check.XXXXXX")" || errf=/dev/null
  verdict="$(cd "$root" && ./scripts/check-baseline --max-seconds "${STOP_CHECK_BASELINE_SECONDS:-120}" 2>"$errf")"
  where="$(cat "$errf" 2>/dev/null)"; [ "$errf" = /dev/null ] || rm -f "$errf"
  [ "$verdict" = pass ] && { forget; exit 0; }
  judged=yes
  out="scripts/check passes with this branch's own copy, but this branch edited the stack adapter files and the merge-base's check does not accept it."
fi

tmp="$(mktemp "${TMPDIR:-/tmp}/stop-check.XXXXXX")" || tmp=""
if [ "$judged" = no ] && [ -n "$tmp" ]; then
  printf '%s\n' "$out" > "$tmp"
  verdict="$(cd "$root" && ./scripts/check-baseline --head-output "$tmp" --max-seconds "${STOP_CHECK_BASELINE_SECONDS:-120}" 2>"$tmp.err")"
  where="$(cat "$tmp.err" 2>/dev/null)"
fi
[ -z "$tmp" ] || rm -f "$tmp" "$tmp.err"
if [ "$verdict" = "fail pre-existing" ]; then
  forget
  echo "scripts/check fails, and it already failed the same way before this branch. Report it as fail (pre-existing at baseline), never as pass." >&2
  exit 0
fi
attempt=""
if [ -n "$counter" ]; then
  n="$(cat "$counter" 2>/dev/null)"; case "$n" in ""|*[!0-9]*) n=0 ;; esac
  if [ "$n" -ge 3 ]; then
    forget
    echo "scripts/check still fails after 3 attempts. Return with gates: { check: fail } and what you tried." >&2
    exit 0
  fi
  n=$((n + 1)); echo "$n" > "$counter"
  attempt=" (attempt $n of 3)"
fi
{
  echo "scripts/check failed (${verdict:-baseline not checked})${attempt}, fix before finishing."
  [ "$verdict" = "fail unclear" ] && echo "It also fails on the merge-base, but not with the same output: compare the two files below before calling anything pre-existing."
  [ -n "$where" ] && echo "$where"
  echo "$out"
} >&2
exit 2
