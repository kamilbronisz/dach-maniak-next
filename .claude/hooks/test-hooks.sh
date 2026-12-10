#!/usr/bin/env bash
# Self-check for the factory hooks. Run: .claude/hooks/test-hooks.sh
set -u
HOOKS="$(cd "$(dirname "$0")" && pwd)"
fail=0

# Builds a throwaway project with one spec referencing Q-001.
project() {
  local dir answered="$1"
  dir="$(mktemp -d "${TMPDIR:-/tmp}/hooks.XXXX")"
  mkdir -p "$dir/specs/a" "$dir/docs/architecture" "$dir/scripts"
  echo 'see [NEEDS CLARIFICATION: Q-001]' > "$dir/specs/a/spec.md"
  if [ "$answered" = yes ]; then
    printf '## Open\n\n## Resolved\n- **Q-001** x\n' > "$dir/docs/architecture/questions.md"
  else
    printf '## Open\n### Q-001: x\n## Resolved\n' > "$dir/docs/architecture/questions.md"
  fi
  printf '#!/usr/bin/env bash\nexit 0\n' > "$dir/scripts/check"; chmod +x "$dir/scripts/check"
  echo "$dir"
}

# expect <name> <expected decision or "none"> <hook> <project dir> <json>
expect() {
  local got
  got="$(echo "$5" | CLAUDE_PROJECT_DIR="$4" bash "$HOOKS/$3" | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null)"
  [ -z "$got" ] && got=none
  if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: expected $2, got $got"; fail=1; fi
}

open="$(project no)"; done_="$(project yes)"
edit() { printf '{"tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$1"; }
bash_() { jq -nc --arg c "$1" '{tool_name:"Bash",tool_input:{command:$c}}'; }

expect "po-gate: code edit with open question"   deny po-gate.sh "$open"  "$(edit "$open/src/x.ts")"
expect "po-gate: code edit after answer"         none po-gate.sh "$done_" "$(edit "$done_/src/x.ts")"
expect "po-gate: plan edit with open question"   none po-gate.sh "$open"  "$(edit "$open/specs/a/plan.md")"
expect "po-gate: relative path"                  deny po-gate.sh "$open"  "$(edit "src/x.ts")"

for c in 'git push -u origin feat/x' 'git push origin HEAD:feat/x' 'git push origin "fix/1-a"' 'git status' \
         'pushd /tmp && git status' 'pushd /tmp && git push origin feat/x' \
         'git push origin chore/upgrade-node-v20.11' 'git push origin release/v1.2.0' 'git push origin hotfix/7-crash'; do
  expect "push-guard: $c" none push-guard.sh "$open" "$(bash_ "$c")"
done
for c in 'git push origin main' 'git push origin develop' 'git push origin feat/x:develop' 'git push origin HEAD:refs/heads/develop' \
         'git -C . push origin main' 'git push origin HEAD:refs/heads/master' \
         'git push --force origin feat/x' 'git push -uf origin feat/x' 'git push origin +feat/x' \
         'git push --force-with-lease origin feat/x' 'git push --delete origin feat/x' 'git push origin :feat/x' \
         'git push' 'git push origin' 'git push origin HEAD' 'cd a && git push --force' \
         'git push origin feat/x && git push origin main' 'git push --all origin' \
         'B=main; git push origin $B' 'git push origin ma\in' 'git push origin $(echo main)' 'git push origin `echo main`' \
         'git push origin ma{in,}' 'git push origin mai?' 'git push origin m*' "$(printf 'git push origin feat/x \\\nmain')" \
         'git push origin feat/x:release' 'git push origin @' 'git push origin wip' 'git push origin feat/../main' \
         'git -c remote.origin.push=refs/heads/main push origin feat/x' 'git push -o x origin feat/x' \
         'git push origin feat/Add-Login' 'git push origin fix/header_bug' 'git push origin feat/new--login' \
         'git push origin feat/-x' 'git push origin feat/x-' 'git push origin release/v1.-2.0' \
         'git push origin release/v1.2.0.' 'git push origin claude/x' 'git push origin unknown/x'; do
  expect "push-guard: $c" ask push-guard.sh "$open" "$(bash_ "$c")"
done

for c in 'gh api repos/o/r/pulls/1/comments' 'gh api -X GET search/issues -f q=x' "gh api graphql -f query='{ viewer { login } }'" \
         'gh api repos/{owner}/{repo}/pulls/3/comments/42/replies -f body=Fixed' 'gh pr comment 3 --body x' 'git status'; do
  expect "gh-guard: $c" none gh-guard.sh "$open" "$(bash_ "$c")"
done
for c in 'gh api -X POST repos/o/r/issues' 'gh api --method PATCH repos/o/r' 'gh api -XPUT repos/o/r/x' \
         'gh api repos/o/r/collaborators/x -f permission=admin' 'gh api repos/o/r/contents/a --input f.json' \
         "gh api graphql -f query='mutation { x }'" 'gh api repos/o/r/pulls/3/comments/42/replies -X DELETE' \
         'gh api $(echo repos/o/r) -f a=b' 'cd x && gh api -F a=1 repos/o/r/hooks' \
         'gh api -fbody=x repos/o/r/issues' 'gh api -X "POST" repos/o/r/issues' 'gh api -X  POST repos/o/r/issues' \
         'gh api --method=POST repos/o/r/issues' 'gh api -X GET -X POST repos/o/r' \
         'gh api repos/o/r/pulls/1/comments/2/replies -f body=x; gh api -X POST repos/o/r/collaborators/x' \
         'gh api repos/o/r/collaborators/x -f a=1 #/pulls/1/comments/2/replies' \
         'gh api repos/o/r/pulls/1/comments/2/replies/x -f a=b' 'gh api graphql -F query=@q.graphql' \
         'gh api graphql --input q.json' '/usr/bin/gh api -f a=b repos/o/r/issues' \
         'gh api --hostname x.example user' 'gh api --hostname=x.example user' "gh api user --hostname 'x.example'"; do
  expect "gh-guard: $c" ask gh-guard.sh "$open" "$(bash_ "$c")"
done
expect "gh-guard: reply body with ; and #" none gh-guard.sh "$open" \
  "$(bash_ "gh api repos/o/r/pulls/3/comments/42/replies -f body='Fixed in abc; see #3'")"

if echo '{}' | CLAUDE_PROJECT_DIR="$open" bash "$HOOKS/stop-check.sh" >/dev/null 2>&1; then echo "ok   stop-check: passing check"; else echo "FAIL stop-check: passing check"; fail=1; fi
printf '#!/usr/bin/env bash\necho broken; exit 1\n' > "$open/scripts/check"
echo '{}' | CLAUDE_PROJECT_DIR="$open" bash "$HOOKS/stop-check.sh" >/dev/null 2>&1
[ $? -eq 2 ] && echo "ok   stop-check: failing check blocks stop" || { echo "FAIL stop-check: failing check"; fail=1; }

# expect_exit <name> <expected exit code> <hook> <project dir> <json>
expect_exit() {
  echo "$5" | CLAUDE_PROJECT_DIR="$4" bash "$HOOKS/$3" >/dev/null 2>&1
  local got=$?
  if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: expected exit $2, got $got"; fail=1; fi
}
read_() { printf '{"tool_name":"Read","tool_input":{"file_path":"%s"}}' "$1"; }

expect_exit "protect-secrets: read a/id.pem"       2 protect-secrets.sh "$open" "$(read_ a/id.pem)"
expect_exit "protect-secrets: edit secrets/x"      2 protect-secrets.sh "$open" "$(edit "$open/secrets/x")"
expect_exit "protect-secrets: bash cat .env.local" 2 protect-secrets.sh "$open" "$(bash_ 'cat .env.local')"
expect_exit "protect-secrets: bash base64 key"     2 protect-secrets.sh "$open" "$(bash_ 'cd a && base64 id.key')"
expect_exit "protect-secrets: read src/a.txt"      0 protect-secrets.sh "$open" "$(read_ src/a.txt)"
expect_exit "protect-secrets: bash ls"             0 protect-secrets.sh "$open" "$(bash_ 'ls -la')"
for c in 'grep KEY .env' 'sed -n 1p .env.local' 'source .env' 'cp .env /tmp/x' 'jq . credentials.json' \
         'cat .env; ls' 'echo "$(cat .env)"' 'cat ~/.ssh/id_rsa' \
         "awk '1' .env" 'cut -d= -f2 .env' 'rg . .env' 'sort .env' 'od -c .env' 'tr -d x < .env' 'diff .env /dev/null' \
         'vim .env.local' 'grep -n KEY .env' 'grep -q KEY .env; cat .env' "$(printf 'grep -q KEY .env\ncat .env')" \
         'cut -d= -f1 .env | xargs' 'grep -c "$(cat .env)" .env' \
         'printenv' 'printenv GH_TOKEN' 'env' 'env | grep TOKEN' 'cd a && env' 'echo $(env)' 'export' 'export -p' \
         'declare -x' 'declare -p GH_TOKEN' 'set' 'set | grep KEY' 'gh auth token' 'gh auth status --show-token' \
         'set -x; ./run' 'set -o xtrace' 'set -euxo pipefail' 'set -e -x' 'bash -x ./run' 'sh -xc ./run' 'zsh -x a' \
         'BASH_XTRACEFD=3 ./run' 'cut -d= -f1 id.key' 'cut -d= -f1 credentials.json' 'cut -d= -f1 a/id.pem' \
         "bash -c 'env'" 'sh -c "export"' '/bin/sh -x a' 'a && bash -x b' \
         "bash -lc 'env'" 'bash -ec "export"' "bash -c \$'env'" 'cut -d= -f1 .env.local.pem' 'cut -d= -f1 .env.x.key'; do
  expect_exit "protect-secrets: bash $c" 2 protect-secrets.sh "$open" "$(bash_ "$c")"
done
for c in 'cat foo.key.ts' 'cat src/config.environment.ts' "git commit -m 'cat api.key.ts'" \
         'cat a.txt; ls .env' 'cat .env.example' \
         'cut -d= -f1 .env' "cut -d'=' -f1 .env.local" 'grep -q API_KEY .env' 'grep -c API_KEY .env' 'grep -l KEY .env' \
         'env FOO=1 ./run' 'wc -l .env' 'ls .env' 'export FOO=1' 'set -euo pipefail' 'bash -c ./run' \
         'git log --oneline' 'grep -x foo a.txt' 'sh ./run -x' 'cut -d= -f1 a/.env.local' 'cut -d= -f1 .npmrc' \
         "grep -rn 'export' src" 'grep "set" scripts/x' "git log --grep='set'" "rg 'env' docs" \
         "gh issue list --search 'env'" 'grep -E "env|x" f' "echo 'set' | wc -l" './scripts/foo.sh -x' 'a.zsh -x'; do
  expect_exit "protect-secrets: bash $c" 0 protect-secrets.sh "$open" "$(bash_ "$c")"
done
expect_exit "protect-secrets: read .ENV (case)"    2 protect-secrets.sh "$open" "$(read_ a/.ENV)"
expect_exit "protect-secrets: read A.PEM (case)"   2 protect-secrets.sh "$open" "$(read_ a/A.PEM)"
expect_exit "protect-secrets: read id_rsa"         2 protect-secrets.sh "$open" "$(read_ /home/u/.ssh/id_rsa)"
expect_exit "protect-secrets: read id_rsa.pub"     2 protect-secrets.sh "$open" "$(read_ id_rsa.pub)"
expect_exit "protect-secrets: read .env.example"   0 protect-secrets.sh "$open" "$(read_ a/.env.example)"
read_ src/a.txt | PATH=/nonexistent /bin/bash "$HOOKS/protect-secrets.sh" >/dev/null 2>&1
[ $? -eq 2 ] && echo "ok   protect-secrets: missing jq blocks" || { echo "FAIL protect-secrets: missing jq blocks"; fail=1; }

write_() { printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$1"; }
expect_exit "protect-infra: edit CLAUDE.md, no marker"        2 protect-infra.sh "$open" "$(edit "$open/CLAUDE.md")"
expect_exit "protect-infra: write agent, no marker"           2 protect-infra.sh "$open" "$(write_ "$open/.claude/agents/coder.md")"
expect_exit "protect-infra: edit REVIEW.md, relative"         2 protect-infra.sh "$open" "$(edit REVIEW.md)"
expect_exit "protect-infra: edit src/app.x"                   0 protect-infra.sh "$open" "$(edit "$open/src/app.x")"
expect_exit "protect-infra: edit docs/adr"                    0 protect-infra.sh "$open" "$(edit "$open/docs/adr/0013-x.md")"
for c in 'touch .claude/.maintenance' 'cd .claude && touch .maintenance' 'echo > .claude/.maintenance' \
         "sed -i '' s/a/b/ CLAUDE.md" 'echo x > .claude/x' 'cp /tmp/a .claude/settings.json' 'tee REVIEW.md < a' \
         "python3 -c \"open('.claude/.maintenance','w')\"" 'ls $(touch .claude/.maintenance)' \
         'ls .claude/.maintenance; touch .claude/.maintenance' 'ls .claude/.maintenance && cp /tmp/a .claude/.maintenance' \
         'echo x > /dev/null; touch .claude/.maintenance' 'find .claude -name .maintenance -exec touch {} +' \
         'ls .claude/.maintenance & touch .claude/.maintenance' 'cat .claude/.maintenance >> .claude/.maintenance' \
         "sed -n 'w .claude/.maintenance' a.txt" 'git diff --output=.claude/.maintenance' \
         'echo `touch .claude/.maintenance`' 'ls .claude/.maintenance >/dev/nullx' \
         "sed -i '' s/a/b/ .claude/worktrees/agent-a1/CLAUDE.md" 'echo x > .claude/worktrees/agent-a1/.claude/hooks/x.sh' \
         'cp a .claude/worktrees/agent-a1/../../.claude/hooks/x.sh' 'cp a .claude/worktrees/agent-a1/../../hooks/x.sh' \
         'rm -rf .claude/worktrees'; do
  expect_exit "protect-infra: bash $c" 2 protect-infra.sh "$open" "$(bash_ "$c")"
done
for c in 'bash .claude/hooks/test-hooks.sh > /dev/null' 'cat CLAUDE.md' 'git add .claude CLAUDE.md' 'ls -la .claude' \
         'ls -la .claude/.maintenance' 'test -e .claude/.maintenance' 'git log -1; ls .claude/.maintenance' \
         'ls -la .claude/.maintenance 2>/dev/null' 'echo .claude/.maintenance' 'find .claude/.maintenance -mmin -120' \
         'find .claude -name .maintenance -mmin -120 2>&1 | head -1' "grep -rn '\\.maintenance' docs/" \
         "git commit -m 'Explain the .claude/.maintenance marker'" 'git log --oneline -- .claude/.maintenance' \
         "sed -i '' s/a/b/ .claude/worktrees/agent-a1/src/app.ts" 'echo x > .claude/worktrees/agent-a1/src/app.ts' \
         'cp a.txt .claude/worktrees/agent-a1/src/b.txt' 'mv .claude/worktrees/agent-a1/a .claude/worktrees/agent-a1/b'; do
  expect_exit "protect-infra: bash $c" 0 protect-infra.sh "$open" "$(bash_ "$c")"
done
expect_exit "protect-infra: edit in an agent worktree, src"       0 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/agent-a1/src/app.ts")"
expect_exit "protect-infra: edit in an agent worktree, CLAUDE.md" 2 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/agent-a1/CLAUDE.md")"
expect_exit "protect-infra: edit in an agent worktree, a hook"    2 protect-infra.sh "$open" "$(write_ "$open/.claude/worktrees/agent-a1/.claude/hooks/x.sh")"
expect_exit "protect-infra: edit through .. out of a worktree"    2 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/a/../../.claude/hooks/x.sh")"
expect_exit "protect-infra: edit through .. to the hooks dir"     2 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/../hooks/x.sh")"
expect_exit "protect-infra: edit of the worktrees dir itself"     2 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/x")"
# RP-023 S1: the path is normalised before it is judged.
expect_exit "protect-infra: edit, // inside a worktree path"       2 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/w//.claude/hooks/x.sh")"
expect_exit "protect-infra: edit, // after the project dir"        2 protect-infra.sh "$open" "$(edit "$open//.claude/hooks/x.sh")"
expect_exit "protect-infra: write, .Claude/ in another case"       2 protect-infra.sh "$open" "$(write_ "$open/.Claude/hooks/x.sh")"
expect_exit "protect-infra: edit, ./ before CLAUDE.md"             2 protect-infra.sh "$open" "$(edit "$open/./CLAUDE.md")"
expect_exit "protect-infra: edit in a worktree, src, still passes" 0 protect-infra.sh "$open" "$(edit "$open/.claude/worktrees/w/src/x")"
# RP-023 R8: a path with a control character is refused before it is normalised (awk reads it line by line).
tool_() { jq -nc --arg t "$1" --arg k "$2" --arg p "$3" '{tool_name:$t,tool_input:{($k):$p}}'; }
expect_exit "protect-infra: edit, LF in the path"                  2 protect-infra.sh "$open" "$(tool_ Edit file_path "$open/a"$'\n'"b/../.claude/hooks/x.sh")"
expect_exit "protect-infra: write, CR in the path"                 2 protect-infra.sh "$open" "$(tool_ Write file_path "$open/a"$'\r'"b/../.claude/hooks/x.sh")"
expect_exit "protect-infra: multiedit, TAB in the path"            2 protect-infra.sh "$open" "$(tool_ MultiEdit file_path "$open/a"$'\t'"b/../CLAUDE.md")"
expect_exit "protect-infra: notebook, LF in the path"              2 protect-infra.sh "$open" "$(tool_ NotebookEdit notebook_path "$open/a"$'\n'"b/../.claude/x.ipynb")"
expect_exit "protect-infra: edit, LF in a src path"                2 protect-infra.sh "$open" "$(tool_ Edit file_path "$open/src/a"$'\n'"b.ts")"
expect_exit "protect-infra: edit, space in a src path, passes"     0 protect-infra.sh "$open" "$(tool_ Edit file_path "$open/src/a b.ts")"
expect_exit "protect-infra: notebook in src, passes"               0 protect-infra.sh "$open" "$(tool_ NotebookEdit notebook_path "$open/src/n.ipynb")"
mkdir -p "$done_/.claude" && touch "$done_/.claude/.maintenance"
expect_exit "protect-infra: edit CLAUDE.md, marker"           0 protect-infra.sh "$done_" "$(edit "$done_/CLAUDE.md")"
expect_exit "protect-infra: bash sed CLAUDE.md, marker"       0 protect-infra.sh "$done_" "$(bash_ "sed -i '' s/a/b/ CLAUDE.md")"
expect_exit "protect-infra: touch marker, marker"             2 protect-infra.sh "$done_" "$(bash_ 'touch .claude/.maintenance')"
expect_exit "protect-infra: rm marker, marker"                0 protect-infra.sh "$done_" "$(bash_ 'rm .claude/.maintenance')"
touch -t 202001010000 "$done_/.claude/.maintenance"
expect_exit "protect-infra: edit CLAUDE.md, expired marker"   2 protect-infra.sh "$done_" "$(edit "$done_/CLAUDE.md")"
expect_exit "protect-infra: bash sed CLAUDE.md, expired"      2 protect-infra.sh "$done_" "$(bash_ "sed -i '' s/a/b/ CLAUDE.md")"

log="$open/.claude/metrics/permission-prompts.log"
echo '{"session_id":"s1","hook_event_name":"Notification"}' | CLAUDE_PROJECT_DIR="$open" bash "$HOOKS/count-prompts.sh"
[ "$(wc -l < "$log" 2>/dev/null)" -eq 1 ] && grep -q ' s1$' "$log" \
  && echo "ok   count-prompts: appends one line" || { echo "FAIL count-prompts: appends one line"; fail=1; }

# Hooks that call the factory tools are tested together with those tools, each where it lives.
if "$HOOKS/../../scripts/tests/run.sh" >/dev/null 2>&1; then echo "ok   factory tools and their hooks (scripts/tests/run.sh)"
else echo "FAIL factory tools and their hooks: run ./scripts/tests/run.sh"; fail=1; fi

rm -rf "$open" "$done_"
exit $fail
