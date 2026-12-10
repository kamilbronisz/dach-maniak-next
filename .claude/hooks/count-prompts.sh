#!/usr/bin/env bash
# Notification (permission_prompt): log every permission prompt the human sees. Feeds metric K1.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
session="$(jq -r '.session_id // "unknown"' 2>/dev/null)" || session=unknown
mkdir -p "$root/.claude/metrics"
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) ${session:-unknown}" >> "$root/.claude/metrics/permission-prompts.log"
exit 0
