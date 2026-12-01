#!/usr/bin/env bash
# chunk-cases.sh — cut one group's cases file into consecutive chunks at body boundaries (issue #1106).
#
# Why: a group file can still be larger than the context a child may hold. `tools/loop/tests/cases/run.sh` is 9 151 lines
# and 199 bodies — more than twice the largest child's context — so every item that touched a `run#` case paid a read it
# could not finish. The axis is *consecutive bodies* in the order the file holds them, never a theme: a chunk is a slice,
# its ids are the slice's own, and nobody has to decide which chunk a new `run#` case belongs to — it goes to the last.
#
# What one pass does, with awk holding no more than the line it writes:
#   1. each body moves into `<group>-<k>.sh`, a new chunk starting only at a body boundary (`<group>-1.sh` is written even
#      when one chunk would do, so the shape is the same for every group);
#   2. each chunk declares its own rows through `loop_shell_cases`, in **the index's order** (a chunk's order is the
#      suite's order, and a move that re-ordered it would change behaviour behind a text move — issue #1130);
#   3. the group's rows leave `LOOP_SHELL_CASES` in the index, because the chunk that holds a body is now the file that
#      answers for it (a row declared twice is a case that runs twice);
#   4. the group's entry in `LOOP_CASE_FILES` becomes the chunk list, in order, and the group file is retired;
#   5. the id set is asserted to survive — before and after, each id answering from exactly one file.
#
# Usage: chunk-cases.sh <group> [--size <lines>] [--dry-run] [--list] [--root <dir>] [--cases <path>]
#   --size defaults to 1 100 lines (a quarter of the largest child's context, and under the 1 500-line source bound).
#   --list prints `<id> <tab> <chunk file>` for the tree as it stands and runs nothing.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 2
root=$PWD

conf=tools/loop/loop.conf
index_rel=tools/loop/tests/loop-case-index.sh
group=""
size=1100
dry_run=0
list_only=0
while [ $# -gt 0 ]; do
  case "$1" in
    --size) [ $# -ge 2 ] || { printf 'chunk-cases: --size needs a value\n' >&2; exit 2; }; size="$2"; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    --list) list_only=1; shift ;;
    --root) [ $# -ge 2 ] || { printf 'chunk-cases: --root needs a value\n' >&2; exit 2; }; root="$2"; shift 2 ;;
    --cases) [ $# -ge 2 ] || { printf 'chunk-cases: --cases needs a value\n' >&2; exit 2; }; cases_rel="$2"; shift 2 ;;
    --help|-h) sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) printf 'chunk-cases: unknown option %s\n' "$1" >&2; exit 2 ;;
    *) [ -n "$group" ] && { printf 'chunk-cases: one group at a time\n' >&2; exit 2; }; group="$1"; shift ;;
  esac
done
case "$size" in ''|*[!0-9]*) printf 'chunk-cases: --size is a number of lines\n' >&2; exit 2 ;; esac

cases_dir_rel=tools/loop/tests/cases

# The profile's case-file list, as the profile records it: the last record wins (a later line overrides), and a record
# that names nothing means the default file.
case_files() {
  awk -v q="'" '
    $0 ~ /^LOOP_CASE_FILES=/ {
      v = $0; sub(/^LOOP_CASE_FILES=/, "", v); gsub(/^"|"$/, "", v); found = v
    }
    END { if (found == "") print "tools/loop/tests/loop-cases.sh"; else print found }
  ' "$root/$conf"
}

# The scan both readers share (issue #1137): a body is a `case_<group>_<Name>() {` line the file's own shell runs; a line
# inside a here-document or a quoted assignment is text a nested fixture writes, and counting it printed ids the suite
# does not declare.
scan_prelude='
  function scan_text(   p, line) {
    if (hd != "") { if ($0 == hd) hd = ""; return 1 }
    if (sq) { line = $0; sub(/[ \t]+$/, "", line); if (substr(line, length(line), 1) == q) sq = 0; return 1 }
    if ((p = index($0, "<<")) > 0) {
      line = substr($0, p + 2); sub(/^-/, "", line)
      if (substr(line, 1, 1) == q || substr(line, 1, 1) == "\"") line = substr(line, 2)
      if (match(line, /^[A-Za-z_][A-Za-z0-9_]*/)) { hd = substr(line, 1, RLENGTH); return 1 }
    }
    if ((p = index($0, "=")) > 1 && substr($0, 1, p - 1) ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && substr($0, p + 1, 1) == q) {
      line = $0; sub(/[ \t]+$/, "", line)
      if (substr(line, length(line), 1) != q) sq = 1
      return 1
    }
    return 0
  }
'

ids_of() { # <file> → one `group#Name` per body, in file order
  awk -v q="'" "$scan_prelude"'
    scan_text() { next }
    match($0, /^case_[A-Za-z0-9]+_[A-Za-z0-9_]+\(\) \{/) {
      g = $0; sub(/^case_/, "", g); sub(/_.*$/, "", g)
      n = $0; sub(/^case_[A-Za-z0-9]+_/, "", n); sub(/\(\).*$/, "", n)
      print g "#" n
    }
  ' "$1"
}

list_now() { # → `<id>\t<file>` for every id the tree declares now, in profile order
  local rel
  for rel in $(case_files); do
    [ -f "$root/$rel" ] || continue
    ids_of "$root/$rel" | awk -v f="$rel" '{ print $0 "\t" f }'
  done
}

if [ "$list_only" = 1 ]; then
  list_now
  exit 0
fi

[ -n "$group" ] || { printf 'chunk-cases: name the group to chunk (e.g. run)\n' >&2; exit 2; }
cases_rel=${cases_rel:-$cases_dir_rel/$group.sh}
[ -f "$root/$cases_rel" ] || { printf 'chunk-cases: %s holds no cases to chunk\n' "$cases_rel" >&2; exit 1; }

# The ids that must survive, and — the only ordering that matters — the row order the index declared for this group.
ids_before=$(list_now | cut -f1 | sort)
[ -n "$ids_before" ] || { printf 'chunk-cases: the tree declares no case at all\n' >&2; exit 1; }
rows_order=$(sed -n '/^LOOP_SHELL_CASES=(/,/^)/p' "$root/$index_rel" | grep -oE "[a-z0-9-]+#[A-Za-z0-9]+" | awk -F'#' -v g="$group" '$1 == g')
[ -n "$rows_order" ] || rows_order=$(ids_of "$root/$cases_rel" | awk -F'#' -v g="$group" '$1 == g')

if [ "$dry_run" = 1 ]; then
  printf 'chunk-cases: %s holds %s body(ies) and %s row(s); would cut at %s lines\n' \
    "$cases_rel" "$(ids_of "$root/$cases_rel" | grep -c .)" "$(printf '%s\n' "$rows_order" | grep -c .)" "$size"
  exit 0
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/chunk-cases.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
cp "$root/$cases_rel" "$tmp/cases.orig" || exit 1
cp "$root/$conf" "$tmp/conf.orig" || exit 1
cp "$root/$index_rel" "$tmp/index.orig" || exit 1
printf '%s\n' "$rows_order" > "$tmp/rows.order"
# The ids that are *not* this group's stay untouched; the whole set is compared at the end.
printf '%s\n' "$ids_before" | grep -v "^$group#" > "$tmp/ids.other" || true

restore() {
  cp "$tmp/cases.orig" "$root/$cases_rel"
  cp "$tmp/conf.orig" "$root/$conf"
  cp "$tmp/index.orig" "$root/$index_rel"
  rm -f "$root/$cases_dir_rel/$group"-[0-9]*.sh
}

# ── pass 1: each body to a file of its own, keyed by its name (one file open at a time, nothing read whole) ────
mkdir -p "$tmp/b" || exit 1
awk -v q="'" -v dir="$tmp/b" -v g="$group" "$scan_prelude"'
  {
    text = scan_text()
    if (!text && !infile && $0 ~ ("^case_" g "_[A-Za-z0-9_]+\\(\\) \\{")) {
      n = $0; sub("^case_" g "_", "", n); sub("\\(\\).*$", "", n)
      file = dir "/" n ".sh"
      printf "" > file
      infile = 1
    }
    if (!infile) next
    print $0 >> file
    if (!text && $0 == "}") { close(file); infile = 0 }
  }
' "$root/$cases_rel" || { printf 'chunk-cases: the pass over %s failed\n' "$cases_rel" >&2; restore; exit 1; }

# ── pass 2: the index's order decides which chunk a body lands in, and a chunk is filled up to the bound ───────
# Chunk order is the *declared* order, not the order the file happened to hold its bodies in, so the suite lists and
# runs the same sequence it listed before the cut (the lesson of issue #1130): a cut that re-ordered the set would
# change behaviour behind the appearance of a text move.
: > "$tmp/plan"
k=0
lines=0
while IFS= read -r id; do
  [ -n "$id" ] || continue
  name=${id#*#}
  body="$tmp/b/$name.sh"
  [ -f "$body" ] || { printf 'chunk-cases: %s is declared and no body answers it\n' "$id" >&2; restore; exit 1; }
  bsize=$(grep -c . "$body" || true)
  if [ "$k" -eq 0 ] || [ $((lines + ${bsize:-1})) -gt "$size" ]; then
    k=$((k + 1))
    lines=12 # the header this tool writes in front of the bodies
    : > "$tmp/body.$k"
    printf '%s\n' "$id" > "$tmp/plan.$k"
  else
    printf '%s\n' "$id" >> "$tmp/plan.$k"
  fi
  cat "$body" >> "$tmp/body.$k"
  lines=$((lines + ${bsize:-1}))
done <<< "$rows_order"
chunks=$k
[ "${chunks:-0}" -gt 0 ] || { printf 'chunk-cases: the pass found no body to cut\n' >&2; restore; exit 1; }

# ── each chunk declares the rows it holds, in the index's order, and carries their bodies in that order ────────
k=1
while [ "$k" -le "$chunks" ]; do
  f="$root/$cases_dir_rel/$group-$k.sh"
  {
    printf '#!/usr/bin/env bash\n'
    printf '# The cases of group `%s`, chunk %s of %s, cut out of `%s` by `%s` (issue #1106).\n' "$group" "$k" "$chunks" "$cases_rel" "$0"
    printf '# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `%s#` case\n' "$group"
    printf '# goes to the last chunk, and nothing has to be decided about where it belongs.\n'
    printf '#\n'
    printf '# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source\n'
    printf '# (issue #1122), so a row here is a row of the suite and never a second declaration of it.\n'
    printf 'loop_shell_cases() {\n'
    sed -e "s|^|  printf '%s\\\\n' '|" -e "s|\$|'|" "$tmp/plan.$k"
    printf '}\n\n'
    cat "$tmp/body.$k"
  } > "$tmp/$group-$k.new" && mv "$tmp/$group-$k.new" "$f"
  k=$((k + 1))
done

# ── the group's rows leave the index; the chunks answer for them now ─────────────────────────────────────────
awk -v g="$group" '
  BEGIN { inb = 0 }
  /^LOOP_SHELL_CASES=\(/ { inb = 1; print; next }
  inb && /^\)/ { inb = 0; print; next }
  inb && index($0, "\x27" g "#") > 0 { next }
  { print }
' "$tmp/index.orig" > "$tmp/index.new" && cp "$tmp/index.new" "$root/$index_rel" \
  || { printf 'chunk-cases: cannot rewrite %s\n' "$index_rel" >&2; restore; exit 1; }

# ── the profile's entry for the group becomes the chunk list, in order ───────────────────────────────────────
new_list=""
for k in $(seq 1 "$chunks"); do new_list="$new_list $cases_dir_rel/$group-$k.sh"; done
new_list="${new_list# }"
current=$(case_files)
updated=$(printf '%s' "$current" | tr ' ' '\n' | awk -v old="$cases_rel" -v new="$new_list" '
  $0 == old { n = split(new, a, " "); for (i = 1; i <= n; i++) print a[i]; next }
  $0 != "" { print }
' | tr '\n' ' ' | sed 's/ $//')
awk -v want="LOOP_CASE_FILES=\"$updated\"" '
  $0 ~ /^LOOP_CASE_FILES=/ { print want; done = 1; next }
  { print }
  END { if (!done) print want }
' "$root/$conf" > "$tmp/conf.new" && cp "$tmp/conf.new" "$root/$conf" \
  || { printf 'chunk-cases: cannot rewrite %s\n' "$conf" >&2; restore; exit 1; }
rm -f "$root/$cases_rel"

# ── the assertion: the same ids, each answering from exactly one file, and no other group disturbed ──────────
ids_after=$(list_now | cut -f1 | sort)
if [ "$ids_before" != "$ids_after" ]; then
  printf 'chunk-cases: the ids did not survive the cut\n' >&2
  restore
  exit 1
fi
dup=$(list_now | cut -f1 | sort | uniq -d)
if [ -n "$dup" ]; then
  printf 'chunk-cases: these ids answer from more than one file: %s\n' "$(printf '%s' "$dup" | tr '\n' ' ')" >&2
  restore
  exit 1
fi
chunk_ids=$(for k in $(seq 1 "$chunks"); do ids_of "$root/$cases_dir_rel/$group-$k.sh" | awk -F'#' -v g="$group" '$1 == g'; done | sort)
group_before=$(printf '%s\n' "$ids_before" | grep "^$group#" || true)
if [ "$group_before" != "$chunk_ids" ]; then
  printf 'chunk-cases: the %s bodies did not all land in a chunk\n' "$group" >&2
  restore
  exit 1
fi
printf 'chunk-cases: %s bodies in %s chunk(s) of at most %s lines; %s id(s) before and after\n' \
  "$(printf '%s\n' "$group_before" | grep -c .)" "$chunks" "$size" "$(printf '%s\n' "$ids_before" | grep -c .)"
