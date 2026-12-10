# Shared helpers for the factory tools in scripts/. Sourced, never run.
# Needs git and coreutils only; works with bash 3.2 and BSD tools (macOS) and with GNU tools (Linux).

# die <message> [exit code]: usage and "cannot tell" errors exit 3 in every factory tool.
die() { echo "$(basename "$0"): $1" >&2; exit "${2:-3}"; }

# Moves to the top of the repo the caller stands in.
enter_repo() {
  local top
  top="$(git rev-parse --show-toplevel 2>/dev/null)" || return 1
  cd "$top" || return 1
}

# Trunk as `git-flow` defines it: origin's default branch, else main. Prints a ref that exists.
trunk_ref() {
  local t
  t="$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)" && [ -n "$t" ] && { echo "$t"; return 0; }
  for t in origin/main main origin/master master; do
    git rev-parse -q --verify "$t^{commit}" >/dev/null 2>&1 && { echo "$t"; return 0; }
  done
  return 1
}

# merge_base <ref> [base ref]: the commit where <ref> left trunk (or the base given).
merge_base() {
  local base="${2:-}"
  [ -n "$base" ] || base="$(trunk_ref)" || return 1
  git merge-base "$1" "$base" 2>/dev/null
}

sha256() { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }

# section <file> <heading line>: prints the lines of that section, without the heading.
section() { H="$2" awk '$0 == ENVIRON["H"] { on = 1; next } /^## / { on = 0 } on' "$1"; }

# append_to_section <file> <heading line> <new line>: adds the line as the last line of that section.
# A missing section is created at the end of the file.
append_to_section() {
  local file="$1" tmp
  tmp="$(mktemp "${TMPDIR:-/tmp}/factory.XXXXXX")" || return 1
  H="$2" L="$3" awk '
    { a[NR] = $0 }
    END {
      h = ENVIRON["H"]; l = ENVIRON["L"]; s = 0; e = NR
      for (i = 1; i <= NR; i++) if (a[i] == h) { s = i; break }
      if (!s) {
        for (i = 1; i <= NR; i++) print a[i]
        if (NR && a[NR] !~ /^[[:space:]]*$/) print ""
        print h; print ""; print l
        exit
      }
      for (i = s + 1; i <= NR; i++) if (a[i] ~ /^## /) { e = i - 1; break }
      last = e; while (last > s && a[last] ~ /^[[:space:]]*$/) last--
      for (i = 1; i <= NR; i++) {
        print a[i]
        if (i == last) { if (last == s) print ""; print l; if (last == e && e < NR) print "" }
      }
    }' "$file" > "$tmp" && cat "$tmp" > "$file"
  local rc=$?
  rm -f "$tmp"
  return $rc
}

# status_line <file>: line number of the Status line in the file's head (before the first "## " heading), or 0.
status_line() { awk '/^## / { exit } /^Status:/ { n = NR; exit } END { print n + 0 }' "$1"; }

# content_hash <file>: 16 hex characters over everything except the Status line, so recording the acceptance
# does not change the hash and any other edit does.
content_hash() {
  local n; n="$(status_line "$1")"
  awk -v n="$n" 'NR != n' "$1" | sha256 | cut -c1-16
}

# branch_slug <branch>: the slug in a Conventional Branch name (feat/12-login -> login). Empty, or with a "/",
# when the name has none; the caller checks.
branch_slug() { printf '%s' "$1" | sed -E 's#^(feat|fix|hotfix|release|chore|feature|bugfix)/##; s#^[0-9]+-##'; }

# code_files: reads changed paths on stdin and prints those that count as code. Documents (docs/, intent/,
# specs/, top-level *.md) and the factory's own config (factory/, .claude/) are not code; everything else is,
# scripts/ included. `verdict ready` and `merge-gate` share this rule.
code_files() { grep -Ev '^(docs|intent|specs|factory|\.claude)/|^[^/]+\.md$'; }

# review_stop_kinds: reads a review.md on stdin and prints the night_stop kinds its `stop_list:` line names,
# one per line, without `none` (RP-018). Prints "unknown" when the review has no `stop_list:` line or an empty
# one (fails closed). The line is read in any letter case, with markdown emphasis, backticks, a space before
# the colon, as a table row, or as a bullet; an item under it (more indented, or right below it; `-`, `+`, `*`
# or `1.`) is a hit even after `none`, and so is every kind listed after `none` on the line (#37 S2).
review_stop_kinds() {
  awk '
    function word(v,  a) { gsub(/\|/, " ", v); sub(/^[[:space:]:]+/, "", v); split(v, a, /[[:space:]]+/); v = a[1]
      gsub(/^[^[:alnum:]_-]+|[^[:alnum:]_-]+$/, "", v); return v }
    function flush() { if (inl && !got) print "unknown"; inl = 0 }
    { l = tolower($0)
      if (match(l, /^[[:space:]]*\*[[:space:]]/)) l = substr(l, 1, RLENGTH - 2) "- " substr(l, RLENGTH + 1)
      gsub(/[`*]/, "", l); match(l, /^[[:space:]]*/); ind = RLENGTH }
    l ~ /^[[:space:]|>+_-]*stop[_ -]?list_*[[:space:]]*(:|\|)/ {
      flush(); seen = 1; kind = ind; kbul = (l ~ /^[[:space:]]*[-+]/)
      v = l; sub(/^[[:space:]|>+_-]*stop[_ -]?list_*[[:space:]]*(:|\|)/, "", v)
      h = v; sub(/[[:space:]]+(—|–|-+)[[:space:]].*$/, "", h); n = split(h, ps, /[,;]/); got = 0
      for (i = 1; i <= n; i++) { w = word(ps[i]); if (w != "") { print w; got = 1 } }
      inl = 1; blank = 0; next }
    inl && l ~ /^[[:space:]]*$/ { blank = 1; next }
    inl && l ~ /^[[:space:]]*([-+]|[0-9]+[.)])[[:space:]]*[^[:space:]]/ && (ind > kind || (!blank && !kbul && ind == kind)) {
      v = l; sub(/^[[:space:]]*([-+]|[0-9]+[.)])[[:space:]]*/, "", v); w = word(v); if (w != "") { print w; got = 1 }; next }
    { flush() }
    END { flush(); if (!seen) print "unknown" }' | grep -vix 'none'
}
