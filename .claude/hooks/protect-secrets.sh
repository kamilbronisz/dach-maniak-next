#!/usr/bin/env bash
# PreToolUse Read|Edit|Write|Bash: never touch secret files, by path or via shell dumps (cat .env, base64 id.key).
# Exit 2 blocks even in bypassPermissions mode; deny rules alone miss Bash and have known gaps.
# Bash commands are judged in three groups (RP-026):
#   1. readers of a secret file (cat, awk, cut, sort, od, vim, ...); key names only are allowed, as the whole
#      command on one line: `grep -q|-c|-l <pattern> <file>`, and `cut -d= -f1 <file>` on a .env or .npmrc
#      file only (a key or JSON file has no `=` on most lines, so cut would print them whole);
#   2. environment dumps, on every command: printenv, bare env, bare export, export -p, declare -x|-p,
#      bare set, gh auth token, --show-token, --show-sensitive. A bare env, export or set counts at the start
#      of a command, after a separator, in $( or backticks, or as the quoted script of `-c` (also `-lc`, `-ec`,
#      $'…'); a quoted pattern word (grep 'export' src) is not a command, but one after `(`, `|` or `;` inside
#      the pattern is (grep -E '(a|env)' f is blocked). Wrappers pass (/usr/bin/env, sudo env, command env, env -0);
#      `cut` is allowed on `.env.<one segment>`, not on `.env.a.b`;
#   3. shell tracing, on every command: set -x, set -o xtrace, bash|sh|zsh -x, BASH_XTRACEFD.
# printenv and the tracing forms also match inside quotes (a commit message naming them uses git commit -F).
# ponytail: catches only the common forms. The sandbox deny-read list and the Read() deny rules
# in settings.json are the backstop for everything this regex misses (eval, python -c, globs...).
if ! command -v jq >/dev/null; then
  echo "protect-secrets: jq not found, blocking every call until jq is installed." >&2
  exit 2
fi
input="$(cat)"
path="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
cmd="$(jq -r '.tool_input.command // empty' <<<"$input")"

if [ -n "$path" ]; then
  shopt -s nocasematch
  case "/$path" in
    */.env.example) ;;
    */.env*|*.pem|*.key|*.p12|*.pfx|*.jks|*/credentials.json|*/service-account.json|*/.npmrc|*/secrets/*|*/id_rsa*)
      echo "BLOCKED: '$path' may contain secrets. Ask the PO for the value you need." >&2
      exit 2 ;;
  esac
fi
[ -n "$cmd" ] || exit 0

# Groups 2 and 3: a command word starts the command, follows a separator or $( , or opens the quoted script of -c.
start="(^|[;&|(\`]|\\$\\(|[[:space:]]-[[:alpha:]]*c[[:space:]]+(['\"]|\\$'))[[:space:]]*"
stop="[[:space:]]*($|[;&|)\`'\"])"
dump="\bprintenv\b|${start}(env|export|set)${stop}|\bexport[[:space:]]+-p\b|\b(declare|typeset)[[:space:]]+-[[:alpha:]]*[xp]|\bgh[[:space:]]+auth[[:space:]]+token\b|--show-(token|sensitive)\b"
trace="\bset([[:space:]]+[-+][[:alnum:]]+)*[[:space:]]+(-[[:alpha:]]*x|-o[[:space:]]+xtrace\b)|(^|[^[:alnum:]_.-])(bash|sh|zsh)([[:space:]]+-[[:alpha:]]+)*[[:space:]]+-[[:alpha:]]*x|\bBASH_XTRACEFD\b"
if grep -qE "$dump|$trace" <<<"$cmd"; then
  echo "BLOCKED: the command would print environment values or trace a shell, which can expose secrets. Read the one variable you need inside a script without printing it, or ask the PO." >&2
  exit 2
fi

# A secret filename must end at whitespace, a quote, a shell separator or end of line (so foo.key.ts passes).
end="([[:space:]\"';|&)<>]|\$)"
secret="((\.env(\.[^[:space:]\"';|&)<>/]+)?|\.npmrc|\.(pem|key|p12|pfx|jks)|credentials\.json|service-account\.json|id_rsa[^[:space:]\"';|&)<>/]*)$end|(^|[[:space:]/])secrets/)"
reader='\b(cat|head|tail|less|more|base64|xxd|grep|sed|source|cp|jq|awk|cut|rg|tr|sort|uniq|diff|cmp|od|hexdump|strings|nl|tac|rev|paste|fold|dd|vi|vim|nano|view)\b'
cmd="$(sed -E 's/\.env\.example//gI' <<<"$cmd")"

# Group 1, key names only: the whole command, on one line, is one cut or grep that prints no value.
word="[^[:space:];|&<>()\$\`'\"\\\\]+"
envfile="([^[:space:];|&<>()\$\`'\"\\\\]*/)?(\.env(\.[^[:space:];|&<>()\$\`'\"\\\\/.]+)?|\.npmrc)"
keys="^[[:space:]]*(cut[[:space:]]+-d['\"]?=['\"]?[[:space:]]+-f1[[:space:]]+$envfile|grep[[:space:]]+-[[:alpha:]]*[qcl][[:alpha:]]*[[:space:]]+('[^']*'|\"[^\"\$\`\\\\]*\"|$word)[[:space:]]+$word)[[:space:]]*$"
if [[ "$cmd" != *$'\n'* ]] && grep -qE "$keys" <<<"$cmd"; then
  exit 0
fi
if grep -qiE "$reader[^|;&]*$secret" <<<"$cmd"; then
  echo "BLOCKED: the command reads a secret file. Ask the PO for the value you need." >&2
  exit 2
fi
exit 0
