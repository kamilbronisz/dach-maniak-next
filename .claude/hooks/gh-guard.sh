#!/usr/bin/env bash
# PreToolUse Bash: a `gh api` write asks the PO. Reads, GraphQL queries and replies to PR review comments go
# through (ADR-0007); typed gh commands (gh issue, gh pr, gh project) are governed by settings.json.
# Fails closed: anything it cannot parse as one plain `gh api` call asks.
# ponytail: one allowlisted write endpoint; add an endpoint here when a skill needs another raw API write.
ask() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$1"
  exit 0
}
command -v jq >/dev/null || ask "jq missing: gh api needs the PO's confirmation."
cmd="$(jq -r '.tool_input.command // empty')" || cmd=""
w='[^[:alnum:]_-]'
echo "$cmd" | grep -Eq "(^|$w)gh${w}+api($w|\$)" || exit 0
case "$cmd" in *'$'*|*'`'*|*$'\n'*) ask "gh api with shell expansion needs the PO." ;; esac

# Quoted strings become one opaque word Q, so text inside them can't fake flags; then one plain call only.
s="$(echo "$cmd" | sed -E "s/'[^']*'/Q/g; s/\"[^\"]*\"/Q/g")"
case "$s" in *';'*|*'&'*|*'|'*|*'#'*|*"'"*|*'"'*|*'<'*|*'>'*) ask "gh api in a compound command needs the PO." ;; esac
set -f
set -- $s
[ "$1" = gh ] && [ "$2" = api ] || ask "Unparsed gh api call needs the PO."
shift 2
method=""; fields=no; pos=()
while [ $# -gt 0 ]; do
  case "$1" in
    -X|--method) method="$method $2"; shift ;;
    -X*) method="$method ${1#-X}" ;;
    --method=*) method="$method ${1#--method=}" ;;
    -f|-F|--field|--raw-field|--input) fields=yes; shift ;;
    -f*|-F*|--field=*|--raw-field=*|--input=*) fields=yes ;;
    --hostname|--hostname=*) ask "gh api to another host leaves the sandbox's GitHub-only allowlist (HA-015)." ;;
    -H|--header|-q|--jq|-t|--template|--cache|-p|--preview) shift ;;
    -*) ;;
    *) pos+=("$1") ;;
  esac
  shift
done
[ "${#pos[@]}" -eq 1 ] || ask "Unparsed gh api call needs the PO."
ep="${pos[0]#/}"
method="$(echo $method | tr a-z A-Z)"

if [ "$ep" = graphql ]; then
  echo "$cmd" | grep -Eqi 'mutation|@|--input' && ask "A GraphQL mutation or query from a file needs the PO."
  [ -z "$method" ] || [ "$method" = POST ] || ask "Unusual GraphQL method needs the PO."
  exit 0
fi
[ "$method" = GET ] && exit 0
[ -z "$method" ] && [ "$fields" = no ] && exit 0
# The one raw write the factory uses: a reply to a PR review comment (address-pr-comments).
if [ -z "$method" ] || [ "$method" = POST ]; then
  [[ "$ep" != *..* ]] && echo "$ep" | grep -Eq '^repos/[^/]+/[^/]+/pulls/[0-9]+/comments/[0-9]+/replies$' && exit 0
fi
ask "A gh api write needs the PO."
