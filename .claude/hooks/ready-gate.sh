#!/usr/bin/env bash
# PreToolUse Bash: a PR is marked ready only through `gh pr ready <number>`, and only when
# ./scripts/verdict ready says "ready" for the commit the PR is at on GitHub: the latest reviewer,
# verifier and (when e2e is configured) tester verdict is a pass on that diff. A verdict on an older diff
# is void. Verdicts that are not committed and pushed are not in the PR and do not count.
#   - The PR's head commit and branch come from `gh pr view`, not from the checkout the command runs in.
#   - `gh pr create` must open a draft (--draft), so no PR is born ready.
#   - The GraphQL way of marking a PR ready is refused; use `gh pr ready`.
#   - `gh pr ready --undo` (back to draft) goes through.
#   - Once the accept-guard hook is installed (RP-014), the intent, spec and design must also be accepted.
# Fails closed: a command it cannot read as one plain `gh pr ready`, a PR it cannot look up, or hook input
# that is not JSON is blocked.
# Bash is matched by pattern (as in push-guard.sh), so this guard is advisory: a call hidden in a script of the
# agent's own, or built in a way the patterns do not know, is not seen. Quoted, variable and shell-string forms
# (`"gh" pr ready`, `bash -c '...'`, `eval`, `$G pr ready`) are blocked rather than read.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
block() { echo "BLOCKED: $1" >&2; exit 2; }
command -v jq >/dev/null || block "jq missing."
cmd="$(jq -er '.tool_input.command // "" | tostring' 2>/dev/null)" || block "the hook input is not JSON."
case "$cmd" in *gh*) ;; *) exit 0 ;; esac
echo "$cmd" | grep -q 'markPullRequestReadyForReview' \
  && block "mark a PR ready with \`gh pr ready <number>\`, so the ready gate can check it."

# Quoted strings become one opaque word Q, so text inside them is never read as a command.
plain="$(printf '%s' "$cmd" | sed -E "s/'[^']*'/Q/g; s/\"[^\"]*\"/Q/g")"
ready=0; seen=0; pr=""; repo=""
set -f
while IFS= read -r seg; do
  seg="$(printf '%s' "$seg" | sed -E 's/(^|[[:space:]])#.*$//')"   # a comment is not part of the command
  # shellcheck disable=SC2206
  words=($seg)
  n=${#words[@]}; at=-1; verb=-1
  for ((i = 0; i < n; i++)); do case "${words[i]}" in gh|*/gh) at=$i; break ;; esac; done
  [ "$at" -ge 0 ] || continue
  for ((i = at + 1; i < n - 1; i++)); do
    if [ "${words[i]}" = pr ] && { [ "${words[i + 1]}" = ready ] || [ "${words[i + 1]}" = create ]; }; then verb=$i; break; fi
  done
  [ "$verb" -ge 0 ] || continue

  if [ "${words[verb + 1]}" = create ]; then
    draft=no
    for ((i = verb + 2; i < n; i++)); do
      case "${words[i]}" in --draft|--draft=true|-d) draft=yes ;; --*) ;; -*d*) draft=yes ;; esac
    done
    [ "$draft" = yes ] || block "open the PR as a draft (\`gh pr create --draft\`). It is marked ready with \`gh pr ready <number>\`, which the ready gate checks."
    continue
  fi

  seen=$((seen + 1))
  case "$seg" in *'$'*|*'`'*|*'('*) block "\`gh pr ready\` with shell expansion cannot be checked. Name the PR by its number." ;; esac
  undo=no; this=""
  for ((i = at + 1; i < n; i++)); do
    [ "$i" = "$verb" ] || [ "$i" = $((verb + 1)) ] && continue
    case "${words[i]}" in
      --undo) [ "$i" -gt "$verb" ] && undo=yes ;;
      -R|--repo) repo="${words[i + 1]:-}"; i=$((i + 1)) ;;
      --repo=*) repo="${words[i]#--repo=}" ;;
      -R?*) repo="${words[i]#-R}" ;;
      -*) ;;
      *) [ "$i" -gt "$verb" ] && [ -z "$this" ] && this="${words[i]}" ;;
    esac
  done
  [ "$undo" = yes ] && continue
  ready=$((ready + 1)); pr="$this"
done <<EOF
$(printf '%s\n' "$plain" | tr ';&|' '\n\n\n')
EOF
set +f
# Fail closed: text that reads as `pr ready` which the parse above did not take for a call (a quoted or variable
# gh, a shell run from a string) is blocked, so the gate can judge a plain `gh pr ready <n>` instead.
mentions="$(printf '%s\n' "$plain" | grep -Eo 'pr[[:space:]]+ready' | wc -l)"
runner='(^|[[:space:];&|(])(eval|sh|bash|zsh|dash|ksh|source|xargs|env)([[:space:]]|$)|[[:space:]]-c([[:space:]]|$)'
if [ "$mentions" -gt "$seen" ] || { printf '%s' "$cmd" | grep -Eq 'pr[[:space:]]+ready' && printf '%s' "$plain" | grep -Eq "$runner"; }; then
  block "this \`gh pr ready\` is quoted, built from a variable or run through a shell, so the ready gate cannot read it. Run plain \`gh pr ready <number>\` (a PR goes back to draft with \`gh pr ready --undo <number>\`)."
fi
[ "$ready" -gt 0 ] || exit 0
[ "$ready" -eq 1 ] || block "mark one PR ready per command."
[ "$pr" != Q ] && [ "$repo" != Q ] || block "name the PR by its number, without quotes."

# shellcheck disable=SC2086
info="$(cd "$root" && gh pr view ${pr:+"$pr"} ${repo:+-R "$repo"} --json headRefName,headRefOid --jq '.headRefOid + " " + .headRefName' 2>&1)" \
  || block "could not look up the PR (${info:-no answer from gh}). The ready gate judges the commit the PR is at."
oid="${info%% *}"; name="${info#* }"
git -C "$root" cat-file -e "$oid^{commit}" 2>/dev/null \
  || block "the PR is at $oid, which is not in this clone. Push or fetch first."
accepted=""; [ -f "$root/.claude/hooks/accept-guard.sh" ] && accepted="--accepted"
# shellcheck disable=SC2086
out="$(cd "$root" && ./scripts/verdict ready --ref "$oid" --branch "$name" $accepted 2>&1)" && exit 0
block "the PR may not be marked ready (./scripts/verdict ready, PR head $oid):
$out
Run each checker named above again on the current diff, record its verdict with ./scripts/verdict record, commit and push. A file that is not accepted goes back to the PO. A bug fix needs a run.md too."
