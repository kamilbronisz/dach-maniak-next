#!/usr/bin/env bash
# PreToolUse Bash (ADR-0021 Decision 3): an agent merges a PR only into develop, only with
#   gh pr merge <number> --squash --delete-branch --match-head-commit <40-hex sha> --body "Merge-gate: pass <sha>"
# and only when ./scripts/merge-gate <number> --sha <sha> exits 0 on that commit. A script computes, this hook
# enforces, the model never judges. Once applied it is the only local barrier on an agent's merge, so it blocks
# what it cannot read instead of reading it.
#   - A command that mentions a PR merge passes only if the WHOLE command string matches one anchored regex for
#     the gated call (`gated` below): `gh` (or an absolute path ending in /gh), ` pr merge`, then only items
#     from this list, each after one or more spaces:
#       the PR number; --squash or -s; --delete-branch or -d; --match-head-commit <40-hex> (or =<40-hex>);
#       --body/-b/--subject/-t <value> (or =<value>), where the value is a bare word of letters, digits and
#       ._:/@+-, a "double-quoted" string with no ' $ ` \ or !, or a 'single-quoted' string with no ".
#     Nothing before gh (no `cd x &&`, no `GH_REPO=`), nothing after, no newline. So every other flag is refused
#     (--admin, --auto, --merge/-m, --rebase/-r, -R/--repo, --body-file, `--squash=false`, `-sd`), and so is a
#     quote of the other kind inside a quoted value (`--body "a'b" --admin --subject "c'd"`): no reader of this
#     hook pairs quotes differently from bash. Then the PR number, --squash, --delete-branch and
#     --match-head-commit must each appear exactly once.
#   - A mention of a PR merge does not need gh in the command. It is any of: the command's letters and digits
#     alone hold `pr` then `merge` (any case) with only digits or capitals between; a `pr` word followed by
#     `merge` with only flags between (`pr -R o/r merge`, read with quotes, `\` and `+` dropped); the GraphQL
#     mutation mergePullRequest or enable/disablePullRequestAutoMerge; the REST endpoint pulls/<n>/merge with
#     any method. So a gh built at run time (`a=g;b=h; $a$b pr merge`, `$(echo Z2g=|base64 -d) pr merge`,
#     `/opt/homebrew/bin/g? pr merge`), `bash -c`, `eval`, an interpreter (`node -e`, `python3 -c`, a heredoc),
#     `find -exec`, `xargs` or a string in pieces ("gh pr me"+"rge") is blocked. Accepted false positive: a
#     message that names a PR merge (a commit message, a PR comment, a grep) is blocked too; reword it.
#   - A gh call or a `pr` word (any case) whose subcommand is built at run time is blocked whatever the text:
#     after joining quoted pieces, the first word after it that is not a flag holds $, a backtick, `\`, a glob
#     or a brace (`gh pr $(printf mer)$(printf ge)`, `gh pr "$S"`, `gh pr me?ge`, `$G pr $(...)`).
#   - The PR's base and head commit come from `gh pr view`, never from the command: the base must be develop and
#     the sha the PR's head on GitHub (GitHub refuses the merge too if a commit lands after the gate ran).
#   - A `gh alias` that mentions merge, or `gh alias import`, is refused, so a merge cannot hide behind an alias.
#   - `gh api` writes to other endpoints (e.g. `repos/o/r/merges`, a branch merge) are asked for by gh-guard.sh.
#   - Only a command whose letters and digits hold none of gh, pr and merge (any case) exits at once.
# Fails closed: hook input that is not JSON, a missing jq, a command that runs outside a checkout of this project
# (its .cwd, a worktree of it counts), a PR it cannot look up, or a gate that does not exit 0 blocks. Bash is matched by pattern (as in ready-gate.sh), so this guard is advisory against a determined
# author. Out of scope: a call hidden in a script file of the agent's own; a merge through a client other than
# gh (curl or a library calling GitHub's API with a token) in a command that never names the merge; a command
# that builds both `pr` and `merge` at run time from pieces that spell neither (e.g. base64 of the whole call).
export LC_ALL=C
root="${CLAUDE_PROJECT_DIR:-$PWD}"
block() { echo "BLOCKED: $1" >&2; exit 2; }
command -v jq >/dev/null || block "jq missing."
input="$(cat)"
cmd="$(printf '%s' "$input" | jq -er '.tool_input.command // "" | tostring' 2>/dev/null)" || block "the hook input is not JSON."
# The directory the command runs in (Claude Code sends it as .cwd); gh finds the repo from there.
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
# The command's letters and digits alone, as written and lowercased: what quotes, escapes and pieces spell.
compact="$(printf '%s' "$cmd" | tr -cd '[:alnum:]')"
lc="$(printf '%s' "$compact" | tr 'A-Z' 'a-z')"
case "$lc" in *gh*|*pr*|*merge*) ;; *) exit 0 ;; esac
usage="Merge with one plain call: gh pr merge <number> --squash --delete-branch --match-head-commit <40-hex head sha> --body \"Merge-gate: pass <sha>\", after ./scripts/merge-gate <number> --sha <sha> prints merge."

# Other ways to merge: the GraphQL mutations, the REST merge endpoint (any method), an alias.
case "$lc" in *mergepullrequest*|*pullrequestautomerge*)
  block "a GraphQL merge mutation is not allowed; agents merge only with the gated gh pr merge. $usage" ;; esac
norm="$(printf '%s' "$cmd" | tr -d "\"'\\\\" | tr 'A-Z' 'a-z')"
{ printf '%s' "$norm" | grep -Eq 'pulls/[^[:space:]]*/merge' || printf '%s' "$lc" | grep -Eq 'pulls[0-9]*merge'; } \
  && block "the REST endpoint pulls/<n>/merge is not allowed; agents merge only with the gated gh pr merge. $usage"
if printf '%s' "$cmd" | grep -Eq '(^|[^[:alnum:]_-])gh[[:space:]]+alias'; then
  case "$lc" in *merge*) block "a gh alias that mentions merge is not allowed. $usage" ;; esac
  case "$lc" in *aliasimport*) block "gh alias import is not allowed: the aliases in a file cannot be checked. $usage" ;; esac
fi

# Every gh call and every `pr` word: the first word after it that is not a flag must not be built at run time.
# Quotes are dropped (pieces join), `$(` and a backtick become two `$` words (a flag value cannot hide both),
# other parentheses split words, and ; & | and newlines split commands.
set -f
while IFS= read -r seg; do
  # shellcheck disable=SC2206
  words=($seg)
  n=${#words[@]}
  for ((at = 0; at < n; at++)); do
    case "${words[at]}" in gh|*/gh|pr) ;; *) continue ;; esac
    i=$((at + 1))
    while [ "$i" -lt "$n" ]; do
      case "${words[i]}" in -r|--repo|--hostname) i=$((i + 2)) ;; -*) i=$((i + 1)) ;; *) break ;; esac
    done
    case "${words[i]:-}" in *[\$\`\\\?\*\[\{\~\<\>]*)
      set +f; block "a gh or gh pr subcommand built from a variable, a command substitution, an escape or a glob cannot be checked; write it as a plain word. $usage" ;;
    esac
  done
done <<EOF
$(printf '%s\n' "$cmd" | tr -d "\"'" | sed -e 's/\$(/$ $ /g' -e 's/`/ $ $ /g' | tr '()' '  ' | tr ';&|' '\n\n\n' | tr 'A-Z' 'a-z')
EOF
set +f

# A mention of a PR merge: `pr...merge` in the letters and digits alone (only digits or capitals between), or a
# `pr` word followed by `merge` with only flags between, once quotes, backslashes and `+` are dropped and other
# punctuation splits words. The GraphQL and REST forms were blocked above.
mt=0
printf '%s' "$compact" | grep -Eq '[pP][rR][^a-z]*[mM][eE][rR][gG][eE]' && mt=1
joined="$(printf '%s' "$cmd" | tr -d "\"'\\\\+" | tr -c 'A-Za-z0-9/_.=-' ' ' | tr 'A-Z' 'a-z')"
set -f
# shellcheck disable=SC2206
toks=($joined)
set +f
n=${#toks[@]}
for ((at = 0; at < n && mt == 0; at++)); do
  [ "${toks[at]}" = pr ] || continue
  i=$((at + 1))
  while [ "$i" -lt "$n" ]; do
    case "${toks[i]}" in -r|--repo|--hostname) i=$((i + 2)) ;; -*) i=$((i + 1)) ;; *) break ;; esac
  done
  [ "${toks[i]:-}" = merge ] && mt=1
done
[ "$mt" = 1 ] || exit 0

# The whole command must be the gated call. One item of the call, and the call itself:
q="'"
bare='[A-Za-z0-9._:/@+-]+'
dq='"[^"$`\!'"$q"']*"'
sq="$q[^$q\"]*$q"
item="(--squash|-s|--delete-branch|-d|--match-head-commit[ =][0-9a-f]{40}|(--body|-b|--subject|-t)[ =]($bare|$dq|$sq)|[1-9][0-9]*)"
gated="^(gh|(/[A-Za-z0-9._-]+)+/gh) pr merge( +$item)* *\$"
case "$cmd" in *[![:print:]]*) block "a command that mentions a PR merge may not hold a newline or a control character: it must be exactly one plain gh pr merge. $usage" ;; esac
if ! [[ $cmd =~ $gated ]]; then
  case "$cmd" in
    *'$'*|*'`'*|*'\'*) block "a command that mentions a PR merge may not hold \$, a backtick or a backslash, even in quotes: it must be exactly one plain gh pr merge. $usage" ;;
  esac
  case "$cmd" in
    "gh pr merge"*|/*"/gh pr merge"*) ;;
    *) block "this command mentions a PR merge but is not a plain gh pr merge (nothing may stand before gh: no cd, no variables such as GH_REPO, no interpreter, no message that names the merge command; flags such as -R/--repo may not stand before merge). $usage" ;;
  esac
  case " $cmd " in
    *" --admin"[\ =]*) block "--admin bypasses GitHub's rules; never used by an agent (ADR-0021)." ;;
    *" --auto"[\ =]*) block "--auto merges later, without the gate; never used by an agent (ADR-0021)." ;;
    *" --merge"[\ =]*|*" -m "*|*" --rebase"[\ =]*|*" -r "*) block "agents squash-merge only (--squash), so a revert is one commit (ADR-0021)." ;;
    *" -R"*|*" --repo"[\ =]*) block "-R/--repo is not allowed: the merge runs on the repo the gate judged." ;;
  esac
  block "gh pr merge must be exactly the gated call: the PR number, --squash (-s), --delete-branch (-d), --match-head-commit <40-hex sha> and at most --body/--subject (-b/-t) with a bare word, a \"...\" value without ' \$ \` \\ ! or a '...' value without \", each flag written on its own, nothing else (no other flag, no ;, &&, |, >, #). $usage"
fi

# Read the items exactly as the regex did, one at a time.
rest="${cmd#* pr merge}"
one="^ +$item"
pr=""; np=0; ns=0; nd=0; nm=0; sha=""
while [[ $rest =~ $one ]]; do
  it="${BASH_REMATCH[1]}"
  rest="${rest:${#BASH_REMATCH[0]}}"
  case "$rest" in ""|" "*) ;; *) block "gh pr merge must be exactly the gated call. $usage" ;; esac
  case "$it" in
    --squash|-s) ns=$((ns + 1)) ;;
    --delete-branch|-d) nd=$((nd + 1)) ;;
    --match-head-commit*) nm=$((nm + 1)); sha="${it#--match-head-commit?}" ;;
    [1-9]*) np=$((np + 1)); pr="$it" ;;
  esac
done
case "$rest" in *[!\ ]*) block "gh pr merge must be exactly the gated call. $usage" ;; esac
[ "$np" = 1 ] || block "name one PR, by its number. $usage"
[ "$ns" = 1 ] || block "write --squash (or -s) once. $usage"
[ "$nd" = 1 ] || block "write --delete-branch (or -d) once. $usage"
[ "$nm" = 1 ] || block "write --match-head-commit <sha> once. $usage"
printf '%s' "$sha" | grep -Eq '^[0-9a-f]{40}$' || block "--match-head-commit needs the full 40-hex head sha, not $sha. $usage"
# gh merges PR <n> of the repo it finds from the command's directory, and the gate judged PR <n> of this project:
# both must be the same repo (a worktree of it counts), or a fork's PR with the same number could be merged.
gitdir() { (cd "$1" 2>/dev/null && cd "$(git rev-parse --git-common-dir 2>/dev/null)" 2>/dev/null && pwd -P); }
here="$(gitdir "${cwd:-$PWD}")"; mine="$(gitdir "$root")"
[ -n "$mine" ] && [ "$here" = "$mine" ] \
  || block "the command runs in ${cwd:-$PWD}, which is not a checkout of this project ($root). Run the merge from the project."

info="$(cd "$root" && gh pr view "$pr" --json baseRefName,headRefOid --jq '.baseRefName + " " + .headRefOid' 2>&1)" \
  || block "could not look up PR #$pr (${info:-no answer from gh}). The merge gate judges the PR as GitHub has it."
base="${info%% *}"; oid="${info#* }"
[ "$base" = develop ] || block "PR #$pr targets ${base:-nothing}: agents merge only into develop. Only the PO merges into main or any other branch."
[ "$oid" = "$sha" ] || block "PR #$pr is at $oid on GitHub, not $sha. Run ./scripts/merge-gate $pr --sha $oid on the current head."
[ -x "$root/scripts/merge-gate" ] || block "./scripts/merge-gate is missing, so the merge cannot be checked."
out="$(cd "$root" && ./scripts/merge-gate "$pr" --sha "$sha" 2>&1)" && exit 0
block "the merge gate refuses PR #$pr at $sha (./scripts/merge-gate):
$out
Fix what is marked FAIL (or leave the PR to the PO, with the reason in \"Needs human eyes\"), then run the gate again."
