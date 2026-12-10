#!/usr/bin/env bash
# PreToolUse Edit|Write: no code changes while a spec waits on an open PO question.
# Artifacts (specs, intent, docs, factory, .claude, CLAUDE.md, REVIEW.md) stay editable.
# ponytail: any open referenced question blocks all code; map questions per feature when features run in parallel.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
path="$(jq -r '.tool_input.file_path // empty')"
[ -z "$path" ] && exit 0
rel="${path#"$root"/}"

case "$rel" in
  specs/*|intent/*|docs/*|factory/*|.claude/*|.github/*|CLAUDE.md|REVIEW.md) exit 0 ;;
esac

questions="$root/docs/architecture/questions.md"
[ -f "$questions" ] || exit 0
open="$(sed -n '/^## Open/,/^## Resolved/p' "$questions" | grep -oE '^### Q-[0-9]+' | cut -c5-)"
[ -z "$open" ] && exit 0

for q in $(cat "$root"/specs/*/spec.md 2>/dev/null | grep -oE 'NEEDS CLARIFICATION: Q-[0-9]+' | cut -d' ' -f3 | sort -u); do
  if echo "$open" | grep -qx "$q"; then
    jq -nc --arg q "$q" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",
      permissionDecisionReason:("\($q) czeka na decyzję PO (docs/architecture/questions.md). Pracuj nad czymś niezależnym albo zakończ ze stanem blocked.")}}'
    exit 0
  fi
done
