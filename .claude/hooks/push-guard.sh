#!/usr/bin/env bash
# PreToolUse Bash: a risky git push asks the PO (ADR-0007): main/master/develop, HEAD, force, delete, --all/--mirror,
# no branch named, or more than one push in the command. A push of a named feature branch goes through.
ask() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$1"
  exit 0
}
command -v jq >/dev/null || ask "jq missing: git push needs the PO's confirmation."
cmd="$(jq -r '.tool_input.command // empty')" || cmd=""
w='[^[:alnum:]_-]'
echo "$cmd" | grep -Eq "(^|$w)git($w.*)?${w}push($w|\$)" || exit 0
[ "$(echo "$cmd" | grep -Eo "(^|$w)push($w|\$)" | wc -l)" -eq 1 ] || ask "Several pushes in one command need the PO."
# The hook sees the text, not what the shell expands it to: fail closed on expansion, escapes and line breaks.
case "$cmd" in *'$'*|*'`'*|*'\'*|*'('*|*'{'*|*'*'*|*'?'*|*'~'*|*'['*|*$'\n'*) ask "A push with shell expansion needs the PO." ;; esac
echo "$cmd" | grep -Eq "(^|$w)git$w(.*$w)?-c($w|\$)" && ask "A push with git -c config needs the PO."

# Arguments of the push, up to the next ; & |
args="$(echo "$cmd" | sed -E "s/.*(^|$w)push($w|\$)/\2/; s/[;&|].*//; s/[\"']//g")"
set -f
pos=()
for a in $args; do
  case "$a" in
    -f|--force|--force-*|-d|--delete|--mirror|--all|--prune|-[!-]*[fd]*) ask "Force push, delete or push-all needs the PO." ;;
    -*) ;;
    *) pos+=("$a") ;;
  esac
done
[ "${#pos[@]}" -ge 2 ] || ask "A push without a branch named needs the PO."
for ref in "${pos[@]:1}"; do
  case "$ref" in +*|:*) ask "Force push or branch deletion needs the PO." ;; esac
  dst="${ref##*:}"; dst="${dst#refs/heads/}"
  # Fail closed: only branch names in the github-writing.md convention go through.
  seg='[a-z0-9]+(\.[a-z0-9]+)*'
  echo "$dst" | grep -Eq "^(feat|feature|fix|bugfix|hotfix|release|chore)/$seg(-$seg)*\$" \
    || ask "A push to $dst (not a Conventional Branch name, see github-writing.md) needs the PO."
done
exit 0
