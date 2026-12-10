#!/usr/bin/env bash
# PreToolUse Agent: no `coder` is dispatched while ./scripts/verdict stall says "stall": the last two
# failing rounds of this branch's run share a cause and no strategy change is recorded after them.
# The orchestrator first adds `- strategy: <what changes>` to "## Deviations and corrections" in run.md.
# Other agents are never held back. A branch without a run has nothing to stall on.
# Fails closed: hook input that is not JSON is blocked.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
block() { echo "BLOCKED: $1" >&2; exit 2; }
command -v jq >/dev/null || block "jq missing."
agent="$(jq -er '.tool_input.subagent_type // "" | tostring' 2>/dev/null)" || block "the hook input is not JSON."
[ "$agent" = coder ] || exit 0
out="$(cd "$root" && ./scripts/verdict stall 2>&1)" && exit 0
block "no new coder round yet (./scripts/verdict stall): $out
The last two failing rounds share that cause. Another attempt of the same kind is not a plan. Write what changes as one line in run.md, under \"## Deviations and corrections\": \`- strategy: <back to /plan | a spike | the task split | another approach, named | a /po-question>\`. Then dispatch the coder with that line in its brief."
