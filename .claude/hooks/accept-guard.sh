#!/usr/bin/env bash
# PreToolUse Edit|Write|MultiEdit|Bash: only the Project Owner accepts an intent, spec or design, with
# ./scripts/accept in their own terminal. An agent may not run that command and may not write an accepted
# Status line into intent/ or specs/. Everything else in those files stays editable; an edit after
# acceptance is caught by the hash (./scripts/accept-check).
#
# This is a guard against accidents and plain attempts, not a lock. Edit and Write are judged by the file
# as it would be after the change. Bash is matched by pattern, as in protect-infra.sh: a call hidden in a
# script of the agent's own, or a Status line built from pieces, is not seen. And nothing kept in a file
# an agent can write can prove that the PO accepted. The lock is an approval recorded by GitHub under the
# PO's own account, once agents work under an identity of their own (RP-014, second stage).
# Fails closed: hook input that is not JSON, or a missing jq, is blocked.
root="${CLAUDE_PROJECT_DIR:-$PWD}"
block() { echo "BLOCKED: $1 Only the PO accepts: ./scripts/accept <file> in the PO's own terminal. Check with ./scripts/accept-check <file>." >&2; exit 2; }
command -v jq >/dev/null || block "jq missing."
input="$(cat)"
cmd="$(printf '%s' "$input" | jq -er '.tool_input.command // "" | tostring' 2>/dev/null)" || block "The hook input is not JSON."

if [ -n "$cmd" ]; then
  # 0. RP-022: a command that only reads or only commits is not judged by the text in its quotes. The whole
  # command must have one of two shapes, so no quote can hide another command: (a) grep, cat, head, tail, wc,
  # ls, or git log|diff|show|status|blame, with bare words and literal strings ('…', or "…" without $ ` \), no
  # --output, stderr at most to &1 or /dev/null, piped at most into grep, head, tail, wc, sort (short options
  # without o: -o writes a file) or uniq (one file at most: a second one is written; RP-023 S2); (b) git
  # commit whose messages are literal (-m '…', -m "…", -m "$(cat <<'EOF' … EOF)", or -F - <<'EOF' … EOF), after
  # at most one `git add <paths> &&` and before at most one `&& git status|log`. Words are split on spaces and
  # tabs only: a newline separates commands, so it ends the shape.
  literal_only='
    def sp: "[ \\t]"; def lit: "(?:\\x27[^\\x27]*\\x27|\"[^\"$`\\\\]*\")"; def word: "[^\\s;&|<>()\\x27\"$`\\\\]+";
    def args: "(?:" + sp + "+(?:" + lit + "|" + word + ")+)*"; def flags: "(?:" + sp + "+-[-a-zA-Z0-9]+)*";
    def eof($n): "\\x27(?<" + $n + ">[A-Za-z_]+)\\x27\\n(?:(?!\\k<" + $n + ">\\n)[^\\n]*\\n)*\\k<" + $n + ">";
    ("\\A(?![\\s\\S]*--output)" + sp + "*(?:grep|cat|head|tail|wc|ls|git" + sp + "+(?:log|diff|show|status|blame))" + args
      + "(?:" + sp + "+2>(?:&1|/dev/null))?(?:" + sp + "*\\|" + sp + "*(?:(?:grep|head|tail|wc)" + args
      + "|sort(?:" + sp + "+(?:-[a-np-zA-Z0-9,.:]*|(?!-)" + word + "))*|uniq(?:" + sp + "+-[a-zA-Z0-9]+)*(?:" + sp + "+(?:-|(?!-)" + word + "))?))*\\s*\\z") as $read
    | ("\\A" + sp + "*(?:git" + sp + "+add(?:" + sp + "+" + word + ")+" + sp + "*&&" + sp + "*)?git" + sp + "+commit" + flags
      + "(?:(?:" + sp + "+(?:-m|--message)(?:=|" + sp + "+)(?:" + lit + "|\"\\$\\(cat <<" + eof("d") + "\\n\\s*\\)\"))+" + flags
      + "(?:" + sp + "*&&" + sp + "*git" + sp + "+(?:status|log)" + flags + ")?|" + sp + "+(?:-F|--file)(?:=|" + sp + "*)-" + sp + "*<<" + eof("e") + ")\\s*\\z") as $commit
    | test($read) or test($commit)'
  printf '%s' "$cmd" | jq -Rse "$literal_only" >/dev/null 2>&1 && exit 0

  # 1. The accept script, named by path, by a glob that matches it, or bare after a cd into scripts/.
  named=no
  echo "$cmd" | grep -Eq '(^|[^[:alnum:]_.-])[^[:space:];&|]*/accept($|[^[:alnum:]_./-])' && named=yes
  word='(^|[[:space:]"'"'"'])accept([[:space:]"'"'"';&|)]|$)'
  into_scripts='(cd|pushd)[[:space:]]+[^;&|]*scripts/?["'"'"']?([[:space:];&|)]|$)'
  echo "$cmd" | grep -Eq "$into_scripts" && echo "$cmd" | grep -Eq "$word" && named=yes
  set -f
  for tok in $(printf '%s' "$cmd" | tr ';&|()<>"'"'"'`' '           '); do
    case "$tok" in *[*?[]*) ;; *) continue ;; esac
    name="${tok##*/}"; dir=""; case "$tok" in */*) dir="${tok%/*}" ;; esac
    case "$dir" in
      *scripts) ;;
      ""|.) case "$cmd" in *scripts*) ;; *) continue ;; esac ;;
      *) continue ;;
    esac
    # shellcheck disable=SC2053
    [[ accept == $name ]] && named=yes
  done
  set +f
  if [ "$named" = yes ]; then
    # Fails closed: such a command passes only when every segment (split on && || ; | and newlines) is a plain
    # read or a git add/commit/diff/log/show/status/blame, ls, cat, head, tail, wc, grep, and the command has no
    # redirection, substitution, subshell or background `&`. A segment that runs anything else is blocked.
    plain='^[[:space:]]*(git[[:space:]]+(add|commit|diff|log|show|status|blame)|ls|cat|head|tail|wc|grep)([[:space:]]|$)'
    ok=yes
    echo "$cmd" | grep -q '[><$`(]' && ok=no
    printf '%s' "$cmd" | sed 's/&&//g' | grep -q '&' && ok=no
    if [ "$ok" = yes ]; then
      segs="$(printf '%s\n' "$cmd" | sed -E 's/(&&|\|\||;|\|)/\
/g')"
      while IFS= read -r seg; do
        [ -n "$(printf '%s' "$seg" | tr -d '[:space:]')" ] || continue
        echo "$seg" | grep -Eq "$plain" || { ok=no; break; }
      done <<< "$segs"
    fi
    [ "$ok" = yes ] || block "An agent may not run scripts/accept."
  fi

  # 2. A shell write of a Status line into intent/ or specs/. Plumbing between file descriptors and to
  # /dev/null is not a write to a file.
  # git's --output writes a file whatever the text is (log/show --format can build a Status line): never into
  # intent/ or specs/.
  q="[\"']"
  echo "$cmd" | grep -Eq "(^|[;&|[:space:](])git[[:space:]].*--output(=|[[:space:]]+)$q?([^[:space:];&|\"']*/)?(intent|specs)/" \
    && block "git --output may not write into intent/ or specs/."
  # #37 S1: a relative --output lands where the command runs. It is refused when the command moves (cd, pushd,
  # git -C, --git-dir, --work-tree) or when the hook's cwd is inside intent/ or specs/.
  if echo "$cmd" | grep -Eq "(^|[;&|[:space:](])git[[:space:]].*--output(=|[[:space:]]+)$q?[^/[:space:]\"']"; then
    echo "$cmd" | grep -Eq "(^|[;&|[:space:](])(cd|pushd)[[:space:]]|[[:space:]](-C|--git-dir|--work-tree)([=[:space:]])" \
      && block "git --output with a relative path after a change of directory: write to an absolute path outside intent/ and specs/."
    cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
    here="$(cd "${cwd:-.}" 2>/dev/null && pwd -P | tr '[:upper:]' '[:lower:]')"; top="$(cd "$root" 2>/dev/null && pwd -P | tr '[:upper:]' '[:lower:]')"
    case "${here#"$top"/}/" in intent/*|specs/*) block "git --output with a relative path from inside intent/ or specs/." ;; esac
  fi
  bare="$(printf '%s' "$cmd" | sed -E 's/[0-9]*>&[0-9-]+//g; s/&?[0-9]*>>?[[:space:]]*\/dev\/(null|stderr|stdout)//g')"
  if echo "$bare" | grep -Eiq 'accepted|status[[:space:]]*:' && echo "$bare" | grep -Eq '(^|[^[:alnum:]_-])(intent|specs)/'; then
    echo "$bare" | grep -Eq '>|(^|[;&|[:space:]])(sed[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*-[a-zA-Z]*i|perl[[:space:]]+-[a-zA-Z]*i|(tee|cp|mv|dd|ed|ex|install|patch)[[:space:]])' \
      && block "A shell command may not write a Status line into intent/ or specs/."
    # RP-023 S2: sort with -o or --output, and uniq with a second file, write that file.
    echo "$bare" | grep -Eq '(^|[;&|[:space:]])sort[[:space:]]([^;&|]*[[:space:]])?(-[[:alnum:]]*o|--o)' \
      && block "A shell command may not write a Status line into intent/ or specs/."
    # RP-023 S2, round 2: uniq's operands are counted after its options and their arguments (-f, -s, -w, also at
    # the end of a cluster such as -cf; --skip-fields, --skip-chars, --check-chars without "="): two or more write
    # the last one.
    printf '%s\n' "$bare" | awk '{ gsub(/&&|\|\||;|\||&/, "\n"); m = split($0, seg, "\n")
      for (j = 1; j <= m; j++) { nf = split(seg[j], w, /[[:space:]]+/); u = 0; n = 0; opts = 1
        for (i = 1; i <= nf; i++) { a = w[i]; if (a == "") continue
          if (!u) { if (a ~ /(^|\/)uniq$/) u = 1; continue }
          if (opts && a == "--") { opts = 0; continue }
          if (opts && a ~ /^--(skip-fields|skip-chars|check-chars)$/) { i++; continue }
          if (opts && a ~ /^--./) continue
          if (opts && a ~ /^-[^-]/) { if (a ~ /^-[[:alpha:]]*[fsw]$/) i++; continue }
          n++ }
        if (n >= 2) bad = 1 } }
      END { exit !bad }' && block "A shell command may not write a Status line into intent/ or specs/."
    echo "$bare" | grep -Eq '(^|[;&|[:space:]])(python[0-9.]*|node|ruby|perl)[[:space:]]' && echo "$bare" | grep -Eq 'write|open\(' \
      && block "A shell command may not write a Status line into intent/ or specs/."
  fi
  exit 0
fi

path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"
# RP-023 R10: a path with a newline or another control character is refused before it is normalised: awk below
# reads it line by line, while the tool resolves the whole path (as protect-infra.sh, RP-023 R8).
printf '%s' "$input" | jq -e '(.tool_input.file_path // "") | test("[[:cntrl:]]")' >/dev/null 2>&1 \
  && { echo "BLOCKED: a file path with a control character (newline, CR, TAB, ...) is refused (RP-023 R10)." >&2; exit 2; }
[ -n "$path" ] || exit 0
# The path without "." and "..", through real directories, compared without regard to letter case.
case "$path" in /*) ;; *) path="$root/$path" ;; esac
path="$(printf '%s' "$path" | awk -F/ '{ n = 0; for (i = 1; i <= NF; i++) { if ($i == "" || $i == ".") continue; if ($i == "..") { if (n > 0) n--; continue } part[++n] = $i }
  s = ""; for (i = 1; i <= n; i++) s = s "/" part[i]; print (s == "" ? "/" : s) }')"
dir="$(dirname "$path")"; rest="$(basename "$path")"
while [ ! -d "$dir" ] && [ "$dir" != / ]; do rest="$(basename "$dir")/$rest"; dir="$(dirname "$dir")"; done
real="$(cd "$dir" 2>/dev/null && pwd -P)/$rest"
top="$(cd "$root" 2>/dev/null && pwd -P)"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
rel="$(lower "$real")"; rel="${rel#"$(lower "$top")"/}"
case "$rel" in intent/*|specs/*) ;; *) exit 0 ;; esac

# The file as it would be after this edit. A Status line that says accepted and was not there before is refused.
before="$real"; [ -f "$before" ] || before=/dev/null
after="$(printf '%s' "$input" | jq -r --rawfile f "$before" '
  def once($o; $n): if $o == "" then . else split($o) as $p | if ($p | length) < 2 then . else $p[0] + $n + ($p[1:] | join($o)) end end;
  def every($o; $n): if $o == "" then . else split($o) | join($n) end;
  def edit($e): if $e.replace_all == true then every($e.old_string // ""; $e.new_string // "") else once($e.old_string // ""; $e.new_string // "") end;
  .tool_input as $t
  | if $t.content != null then $t.content
    elif $t.edits != null then reduce $t.edits[] as $e ($f; edit($e))
    else $f | edit($t) end' 2>/dev/null)" \
  || after="$(printf '%s' "$input" | jq -r '.tool_input | (.content // ""), (.new_string // ""), ((.edits // [])[] | .new_string // "")' | grep -i 'accepted' | sed 's/^/Status: /')"
status_lines() { grep -Ei '^[[:space:]]*status[[:space:]]*:.*accepted' | sed -E 's/[[:space:]]+$//'; }
new="$(printf '%s\n' "$after" | status_lines | while IFS= read -r line; do status_lines < "$before" | grep -Fqx -- "$line" || printf '%s\n' "$line"; done)"
[ -z "$new" ] || block "An agent may not write an accepted Status line."
exit 0
