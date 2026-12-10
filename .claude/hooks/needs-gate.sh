#!/usr/bin/env bash
# PreToolUse Agent|Task: no `coder` is dispatched for a plan task whose `- needs: HA-NNN` is still open in
# human-actions.md (RP-029). Every coder brief starts with a line `task: <slug> <Tn>[, <Tn>...]`, or
# `task: none — <why>` for work that has no plan task. ./scripts/needs judges each task.
# The orchestrator then starts an independent task and names the HA in its report.
# Other agents are never held back. Fails closed: input that is not JSON, a coder brief without a `task:` line,
# and a task or plan that does not exist are blocked.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
block() { echo "BLOCKED: $1" >&2; exit 2; }
command -v jq >/dev/null || block "jq missing."
input="$(cat)"
agent="$(printf '%s' "$input" | jq -er '.tool_input.subagent_type // "" | tostring' 2>/dev/null)" || block "the hook input is not JSON."
[ "$agent" = coder ] || exit 0
prompt="$(printf '%s' "$input" | jq -r '.tool_input.prompt // "" | tostring' 2>/dev/null)"
line="$(printf '%s\n' "$prompt" | grep -m1 '^task: ')"
[ -n "$line" ] || block "the coder brief has no \`task:\` line. Start the brief with \`task: <slug> <Tn>[, <Tn>]\`, or \`task: none — <why>\` when there is no plan task."
rest="${line#task: }"
case "$rest" in
  none|none\ *) exit 0 ;;
esac
slug="${rest%% *}"
tasks="$(printf '%s' "${rest#"$slug"}" | tr ',' ' ')"
[ -n "$slug" ] && [ -n "$tasks" ] || block "bad \`task:\` line: '$line'. Use \`task: <slug> <Tn>[, <Tn>]\` or \`task: none — <why>\`."
held=""
for t in $tasks; do
  out="$(cd "$root" && ./scripts/needs "$slug" "$t" 2>&1)"; rc=$?
  case "$rc" in
    0) ;;
    1) held="$held ${out#open }" ;;
    *) block "./scripts/needs $slug $t could not judge the task: $out" ;;
  esac
done
[ -z "$held" ] || block "the task waits on an open human action:${held}. Do not dispatch this coder. Start an independent task instead and name the HA in your report (human-actions.md)."
exit 0
