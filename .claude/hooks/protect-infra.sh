#!/usr/bin/env bash
# PreToolUse Edit|Write|MultiEdit|NotebookEdit|Bash: rules (.claude/**, CLAUDE.md, REVIEW.md) change only in a
# maintenance run, while the human-created .claude/.maintenance was touched less than 2 hours ago; an older one
# no longer counts, so the run closes by itself. Agents never create or touch the marker (ADR-0012).
# ponytail: Bash writes are caught by pattern (redirect, sed -i, tee, cp, mv, …), not by parsing the shell.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
block() { echo "BLOCKED: $1 Rules change only in a maintenance run (ADR-0012)." >&2; exit 2; }
maintenance() { [ -n "$(find "$root/.claude/.maintenance" -mmin -120 2>/dev/null)" ]; }
command -v jq >/dev/null || block "jq missing."
input="$(cat)"
cmd="$(echo "$input" | jq -r '.tool_input.command // empty')"
rules='(\.claude/|\.claude$|CLAUDE\.md|REVIEW\.md)'

if [ -n "$cmd" ]; then
  # Fails closed: a command that names the marker passes only when every segment (split on && || ; | and
  # newlines) is a read (ls, test, [, stat, cat, head, tail, wc, grep, echo, printf, cd, find without -exec, -ok,
  # -fprint or -fls, git log|status|diff|show|commit) or a plain rm, and the command has no substitution, no
  # background `&`, no git --output and no redirection other than to /dev/null or between descriptors (RP-022).
  if echo "$cmd" | grep -q '\.maintenance'; then
    m="Only the PO creates .claude/.maintenance."
    bare="$(printf '%s' "$cmd" | sed -E 's/[0-9]*>&[0-9-]+//g; s/&?[0-9]*>>?[[:space:]]*\/dev\/null([[:space:];&|]|$)/\1/g')"
    printf '%s' "$bare" | grep -q '[<>`]\|\$(' && block "$m"
    printf '%s' "$bare" | sed 's/&&//g' | grep -q '&' && block "$m"
    printf '%s' "$bare" | grep -Eq '(^|[[:space:]])-(exec|execdir|ok|okdir|fprint|fprint0|fprintf|fls)([[:space:]]|$)|--output' && block "$m"
    reads='^[[:space:]]*(ls|test|\[|stat|cat|head|tail|wc|grep|echo|printf|cd|rm|find|git[[:space:]]+(log|status|diff|show|commit))([[:space:]]|$)'
    while IFS= read -r seg; do
      [ -n "$(printf '%s' "$seg" | tr -d '[:space:]')" ] || continue
      printf '%s\n' "$seg" | grep -Eq "$reads" || block "$m"
    done <<< "$(printf '%s\n' "$bare" | sed -E 's/(&&|\|\||;|\|)/\
/g')"
  fi
  maintenance && exit 0
  # RP-022: a path inside an agent worktree (.claude/worktrees/<name>/) is judged as the same path in that tree:
  # its .claude/, CLAUDE.md and REVIEW.md are rule files, its other files are not. A command with `..` in a
  # path is judged as written.
  wcmd="$cmd"
  case "$cmd" in *../*|*/..*) ;; *) wcmd="$(printf '%s' "$cmd" | sed -E 's#\.claude/worktrees/[A-Za-z0-9_][A-Za-z0-9_.-]*/##g')" ;; esac
  echo "$wcmd" | grep -Eq ">>?[[:space:]]*[^[:space:]]*$rules|(^|[;&|[:space:]])(sed[[:space:]]+-i|perl[[:space:]]+-[a-z]*i|tee|cp|mv|rm|touch|ln|install|truncate)[[:space:]].*$rules" \
    && block "Bash write to a rule file."
  exit 0
fi

path="$(echo "$input" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')"
# RP-023 R8: a path with a newline or another control character is refused before anything else: awk below reads
# it line by line, while the tool resolves the whole path.
printf '%s' "$input" | jq -e '(.tool_input.file_path // .tool_input.notebook_path // "") | test("[[:cntrl:]]")' >/dev/null 2>&1 \
  && { echo "BLOCKED: a file path with a control character (newline, CR, TAB, ...) is refused (RP-023 R8)." >&2; exit 2; }
[ -z "$path" ] || maintenance && exit 0
# RP-023 S1: the path without "//", "." and "..", through real directories, compared in lower case, as
# accept-guard.sh does: a doubled slash or another letter case is the same file.
case "$path" in /*) ;; *) path="$root/$path" ;; esac
path="$(printf '%s' "$path" | awk -F/ '{ n = 0; for (i = 1; i <= NF; i++) { if ($i == "" || $i == ".") continue; if ($i == "..") { if (n > 0) n--; continue } part[++n] = $i }
  s = ""; for (i = 1; i <= n; i++) s = s "/" part[i]; print (s == "" ? "/" : s) }')"
dir="$(dirname "$path")"; rest="$(basename "$path")"
while [ ! -d "$dir" ] && [ "$dir" != / ]; do rest="$(basename "$dir")/$rest"; dir="$(dirname "$dir")"; done
real="$(cd "$dir" 2>/dev/null && pwd -P)" || real="$dir"
top="$(cd "$root" 2>/dev/null && pwd -P)" || top="$root"
rel="$(printf '%s/%s' "${real%/}" "$rest" | tr '[:upper:]' '[:lower:]')"; rel="${rel#"$(printf '%s' "$top" | tr '[:upper:]' '[:lower:]')"/}"
case "$rel" in .claude/worktrees/[a-z0-9_]*/*) rel="${rel#.claude/worktrees/*/}" ;; esac
case "$rel" in
  .claude/*|claude.md|review.md) block "Edit of a rule file." ;;
esac
exit 0
