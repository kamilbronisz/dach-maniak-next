#!/usr/bin/env bash
# PreToolUse (every tool) and UserPromptSubmit: the context budget (RP-011, Q-038 A).
# Measures the calling agent's context use from its transcript: the input side of its last model call
# (input_tokens + cache_creation_input_tokens + cache_read_input_tokens, as the status line's used_percentage)
# against context_window_tokens in factory/project-owner.yaml.
# - From context_soft_pct on, and again every 3 points more, it adds a note to the agent's context: start no new
#   task, reach the safe point, hand off. A file per session and agent in the git directory keeps it from
#   repeating after every call. On UserPromptSubmit the note is added every time.
# - From context_hard_pct on, a PreToolUse call is denied unless it is part of the hand-off: Read; Edit or Write of
#   docs/status.md or specs/<slug>/run.md; Bash that starts with git add|commit|status|diff|log. The first denial
#   leaves context-guard-<session>-<agent>.hard in the git directory; stop-check.sh reads it.
# A subagent (agent_id in the input) is measured from its own transcript: transcript_path when that is already
# agent-<agent_id>.jsonl, else <transcript_path without .jsonl>/subagents/agent-<agent_id>.jsonl. When neither
# exists, nothing is measured.
# Only the last 512 KB of the transcript are read (RP-023 S3): a usage line further back is not measured.
# Fails open: no jq, no settings, no transcript or no usage line means exit 0 and no output. It guards against
# drift, not against an agent that wants past it.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
command -v jq >/dev/null || exit 0
input="$(cat)"
field() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }
event="$(field .hook_event_name)"; sid="$(field .session_id)"; aid="$(field .agent_id)"; tp="$(field .transcript_path)"
case "$event" in PreToolUse|UserPromptSubmit) ;; *) exit 0 ;; esac
key() { sed -n "s/^$1:[[:space:]]*\([0-9][0-9]*\).*/\1/p" "$root/factory/project-owner.yaml" 2>/dev/null | head -1; }
window="$(key context_window_tokens)"; soft="$(key context_soft_pct)"; hard="$(key context_hard_pct)"
[ -n "$window" ] && [ -n "$soft" ] && [ -n "$hard" ] && [ "$window" -gt 0 ] || exit 0
[ -n "$tp" ] || exit 0
file="$tp"; main=yes
if [ -n "$aid" ]; then
  main=no
  case "$tp" in */agent-"$aid".jsonl) ;; *) file="${tp%.jsonl}/subagents/agent-$aid.jsonl" ;; esac
fi
[ -f "$file" ] || exit 0
used="$(tail -c 524288 "$file" | sed 1d | jq -Rr --arg main "$main" '
  fromjson? | select(.type == "assistant" and .message.usage != null and .message.model != "<synthetic>")
  | select($main == "no" or (.isSidechain // false) == false)
  | .message.usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)' 2>/dev/null | tail -1)"
case "$used" in ''|*[!0-9]*) exit 0 ;; esac
pct=$((used * 100 / window))
[ "$pct" -ge "$soft" ] || exit 0

gd="$(git -C "$root" rev-parse --git-common-dir 2>/dev/null)"
case "$gd" in /*) ;; ?*) gd="$root/$gd" ;; esac
[ -d "$gd" ] || gd="${TMPDIR:-/tmp}"
mark="$gd/context-guard-$(printf '%s-%s' "${sid:-nosession}" "${aid:-main}" | tr -c 'A-Za-z0-9_-' '_')"
handoff="Commit what exists as work in progress (git add, git commit), write the state to docs/status.md (in a build, also specs/<slug>/run.md: what is done, what is next), then stop. A subagent returns its report with the tasks it did not start."
if [ "$pct" -ge "$hard" ] && [ "$event" = PreToolUse ]; then
  ok=no
  case "$(field .tool_name)" in
    Read) ok=yes ;;
    Edit|Write|MultiEdit) case "$(field .tool_input.file_path)" in docs/status.md|*/docs/status.md|specs/*/run.md|*/specs/*/run.md) ok=yes ;; esac ;;
    Bash) field .tool_input.command | grep -Eq '^[[:space:]]*git[[:space:]]+(add|commit|status|diff|log)([[:space:]]|$)' && ok=yes ;;
  esac
  if [ "$ok" = no ]; then
    [ -f "$mark.hard" ] || date +%s > "$mark.hard"
    jq -nc --arg r "Context at ${pct}%, at or past the ceiling of ${hard}% (RP-011). Only the hand-off is allowed now. $handoff" \
      '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
    exit 0
  fi
fi
last="$(cat "$mark" 2>/dev/null)"; case "$last" in ''|*[!0-9]*) last=-99 ;; esac
if [ "$event" = UserPromptSubmit ] || [ "$pct" -ge $((last + 3)) ]; then
  [ "$event" = UserPromptSubmit ] || echo "$pct" > "$mark"
  if [ "$pct" -ge "$hard" ]; then note="Context at ${pct}%, at or past the ceiling of ${hard}% (RP-011). $handoff"
  else note="Context at ${pct}% (budget ${soft}%, ceiling ${hard}%; RP-011). Start no new task. Bring the current task to its safe point, then hand off: $handoff"; fi
  jq -nc --arg e "$event" --arg t "$note" '{hookSpecificOutput:{hookEventName:$e,additionalContext:$t}}'
fi
exit 0
