#!/usr/bin/env bash
# Move a group of cases out of `tools/loop/tests/loop-cases.sh` into `tools/loop/tests/cases/<group>.sh`
# **without reading the cases file** (issue #1131).
#
# The cases file is 25 344 lines and 1 728 633 bytes, about 432 000 tokens: more than twice the largest context a
# child of this loop may hold (`LOOP_ITEM_CONTEXT_MAX_WORKER`). Every item that asked a child to *move* part of it
# was therefore unreadable work — #1129, #1130 and three more children died at the checkpoint in under four minutes
# each, having written nothing. The move is a stream, not a reading: this tool scans the file line by line with
# `awk`, writes each selected body to its own file, rewrites the remainder and edits the index, and the child that
# runs it never loads a line of the cases file into its own context.
#
# What it does, in one run:
#   1. one `awk` pass over the cases file writes each selected `case_<group>_<Name>() { … }` block to
#      `tools/loop/tests/cases/<group>.sh`, and the rest of the file to the remainder;
#   2. the split file's own `loop_shell_cases` prints exactly the bodies that landed in it, read back from that
#      file and not from the pass's expectation of what it moved — the file that answers for a row is the file that
#      defines it (issues #1122, #1138);
#   3. the moved rows are removed from `LOOP_SHELL_CASES` in `tools/loop/tests/loop-case-index.sh`, and their
#      dispatch arms are left where they are: an arm names a function, and the function still exists, one file over;
#   4. the new files are appended to `LOOP_CASE_FILES` in the profile, after the cases file, so the cases file's
#      `loop_shell_cases` — the only one that asks the core for its cases — is still read;
#   5. it asserts that the set of case ids is identical before and after, that every moved id now answers from
#      exactly one file, and that each file it wrote declares the bodies that file holds. A failure restores the
#      three files it wrote and exits non-zero.
#
# What it does not do: it does not decide *which* groups move (#1129/#1130 keep that), it does not chunk a `run#`
# case under its own bound (#1106), and it does not touch a case body — it moves text and proves the ids survived.
#
# Usage:
#   split-cases.sh <group> …            move these groups
#   split-cases.sh --all-but <group> …  move every group except these
#   split-cases.sh --list               print `<id> <tab> <file>` for every id the tree declares now
#   split-cases.sh --case-files         print the `LOOP_CASE_FILES` value the profile carries
#   split-cases.sh --dry-run <group> …  print the plan, write nothing
#
# Options: `--root <dir>` (the tree, default: the repository this script lives in) and
# `--cases <path>` (the cases file, default `tools/loop/tests/loop-cases.sh`).
#
# A second run on an already-split tree changes nothing: it prints `nothing to do` and exits 0 without writing.
set -uo pipefail

me=${BASH_SOURCE[0]%/*}
root=$(cd "$me/../../.." && pwd)
cases_rel=tools/loop/tests/loop-cases.sh
dry_run=0
mode=move

while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#-}" = "$2" ] || { printf 'split-cases: --root needs a value\n' >&2; exit 2; }; root=$2; shift 2 ;;
    --cases) [ $# -ge 2 ] && [ "${2#-}" = "$2" ] || { printf 'split-cases: --cases needs a value\n' >&2; exit 2; }; cases_rel=$2; shift 2 ;;
    --all-but) mode=all-but; shift ;;
    --dry-run) dry_run=1; shift ;;
    --list) mode=list; shift ;;
    --case-files) mode=case-files; shift ;;
    --help|-h) sed -n '1,40p' "$0"; exit 0 ;;
    --) shift; break ;;
    -*) printf 'split-cases: no such option: %s\n' "$1" >&2; exit 2 ;;
    *) groups+=("$1"); shift ;;
  esac
done
[ $# -gt 0 ] && groups+=("$@")

# The tree's three files, as the profile and the suite name them.
cases_dir_rel=tools/loop/tests/cases
index_rel=tools/loop/tests/loop-case-index.sh
conf_rel=tools/loop/loop.conf

conf="$root/$conf_rel"
[ -f "$conf" ] || { printf 'split-cases: no profile at %s\n' "$conf_rel" >&2; exit 1; }

# `LOOP_CASE_FILES` as the profile records it: the last record wins, and an empty record means the default file.
case_files() {
  awk -F= '
    $1 == "LOOP_CASE_FILES" { v = substr($0, length("LOOP_CASE_FILES=") + 1); gsub(/^"|"$/, "", v); found = v }
    END { if (found == "") print "tools/loop/tests/loop-cases.sh"; else print found }
  ' "$conf"
}

# The scan both of this tool's readers share (issue #1137): a body is a `case_<group>_<Name>() {` line the cases file's
# own shell runs, and a line inside a here-document or inside a quoted assignment is the text of a nested suite that
# fixture writes — `tools/loop/tests/loop-cases.sh` writes its fixtures both ways, and a scan that counted those lines
# printed 613 ids where the suite declares 594. `scan_text` answers 1 for such a line, and leaves `hd` holding the
# terminator of an open here-document and `sq` set while a quoted assignment is open; `q` is the quote the shell uses,
# handed in with `-v q`.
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

# The ids a cases file holds, in file order: one `group#Name` per body line. This is a scan, not a read: the shell
# never holds the file, and awk prints only the ids.
ids_of() {
  awk -v q="'" "$scan_prelude"'
    scan_text() { next }
    match($0, /^case_[A-Za-z0-9]+_[A-Za-z0-9_]+\(\) \{/) {
      g = $0; sub(/^case_/, "", g); sub(/_.*$/, "", g)
      n = $0; sub(/^case_[A-Za-z0-9]+_/, "", n); sub(/\(\).*$/, "", n)
      print g "#" n
    }
  ' "$1"
}

# The groups a cases file declares, in file order, without repeating one.
groups_of() {
  ids_of "$1" | awk -F# '!seen[$1]++ { print $1 }'
}

# Every group the tree declares now, across the files the profile names.
groups_now() {
  local rel g
  for rel in $(case_files); do
    [ -f "$root/$rel" ] || continue
    groups_of "$root/$rel"
  done | awk '!seen[$0]++'
}

# `<id> <tab> <cases file>` for every id the tree declares now, in the order the suite reads the files.
list_now() {
  local rel
  for rel in $(case_files); do
    [ -f "$root/$rel" ] || continue
    ids_of "$root/$rel" | while IFS= read -r id; do printf '%s\t%s\n' "$id" "$rel"; done
  done
}

if [ "$mode" = case-files ]; then case_files; exit 0; fi
if [ "$mode" = list ]; then list_now; exit 0; fi

want=()
if [ "$mode" = all-but ]; then
  [ ${#groups[@]} -gt 0 ] || { printf 'split-cases: --all-but needs at least one group\n' >&2; exit 2; }
  keep=" ${groups[*]} "
  for g in $(groups_now); do
    case "$keep" in *" $g "*) continue ;; esac
    want+=("$g")
  done
else
  [ ${#groups[@]} -gt 0 ] || { printf 'split-cases: name at least one group, or --all-but <group> …\n' >&2; exit 2; }
  for g in "${groups[@]}"; do
    if ! groups_now | grep -qxF -- "$g"; then
      printf 'split-cases: no group `%s` in the tree (%s)\n' "$g" "$cases_rel" >&2
      exit 2
    fi
    want+=("$g")
  done
fi

# Which of them are still *in* the cases file: a group whose file already exists and whose bodies have moved is a
# group this run has nothing to do for, and that is what makes a second run a no-op.
pending=()
for g in "${want[@]}"; do
  if ids_of "$root/$cases_rel" | awk -F# -v g="$g" '$1 == g { found = 1 } END { exit !found }'; then
    pending+=("$g")
  fi
done
if [ ${#pending[@]} -eq 0 ]; then
  printf 'nothing to do: %s already answers for %s\n' "$cases_dir_rel" "${want[*]}"
  exit 0
fi

want=("${pending[@]}")

# Every id the tree declares right now, across the files the profile names: the set that has to survive the move is
# the whole tree's, not the cases file's — a group that already answers from its own file is one of its ids too.
ids_now() {
  local rel
  for rel in $(case_files); do
    [ -f "$root/$rel" ] || continue
    ids_of "$root/$rel"
  done | sort
}

ids_before=$(ids_now)
[ -n "$ids_before" ] || { printf 'split-cases: %s declares no case\n' "$cases_rel" >&2; exit 1; }

# A split file that already exists keeps the groups it holds: the tool appends to it, it does not truncate it.
new_files=()
for g in "${want[@]}"; do new_files+=("$cases_dir_rel/$g.sh"); done

if [ "$dry_run" = 1 ]; then
  printf 'split-cases: would move %s\n' "${want[*]}"
  printf 'split-cases: would write %s\n' "${new_files[*]}"
  printf 'split-cases: would append them to LOOP_CASE_FILES (%s)\n' "$(case_files)"
  exit 0
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/split-cases.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
cp "$root/$cases_rel" "$tmp/cases.orig" || exit 1
cp "$conf" "$tmp/conf.orig" || exit 1
if [ -f "$root/$index_rel" ]; then cp "$root/$index_rel" "$tmp/index.orig"; fi

restore() {
  cp "$tmp/cases.orig" "$root/$cases_rel"
  cp "$tmp/conf.orig" "$conf"
  if [ -f "$tmp/index.orig" ]; then cp "$tmp/index.orig" "$root/$index_rel"; fi
  for g in "${want[@]}"; do rm -f "$root/$cases_dir_rel/$g.sh"; done
}

mkdir -p "$root/$cases_dir_rel" || { printf 'split-cases: cannot create %s\n' "$cases_dir_rel" >&2; exit 1; }

# ── one pass: each selected block to its group file, the rest to the remainder ───────────────────────────────
want_list=" ${want[*]} "
for g in "${want[@]}"; do : > "$root/$cases_dir_rel/$g.sh"; done
awk -v dir="$root/$cases_dir_rel" -v want="$want_list" -v rem="$tmp/cases.rem" -v q="'" "$scan_prelude"'
  BEGIN { n = split(want, w, " "); for (i = 1; i <= n; i++) sel[w[i]] = 1; cur = "" }
  {
    text = scan_text()
    if (!text && cur == "" && $0 ~ /^case_[A-Za-z0-9]+_[A-Za-z0-9_]+\(\) \{/) {
      g = $0; sub(/^case_/, "", g); sub(/_.*$/, "", g)
      if (g in sel) cur = g
    }
    if (cur != "") { print $0 >> (dir "/" cur ".sh") } else { print $0 >> rem }
    if (cur != "" && !text && $0 == "}") cur = ""
  }
' "$root/$cases_rel" || { printf 'split-cases: the pass over %s failed\n' "$cases_rel" >&2; restore; exit 1; }

# ── the rows this run moved, read back from the files that received the bodies (issue #1138) ─────────────────
# The pass's end rule is the line `}`, so a body that closes on a shorter line — `  :; }` — leaves the pass inside it
# and the lines that follow, another group's bodies among them, are written into the same file. A row log kept beside
# the text cannot see that; the file that received the text can, and it is the set the suite will select from.
: > "$tmp/rows"
for g in "${want[@]}"; do
  # The row order is the *index's*, not the body order: the declared set is what the suite lists and runs, so a move that
  # re-ordered it would change the suite's behaviour behind the appearance of a pure text move (the case
  # `driver#theCaseIndexIsItsOwnFile` is what caught this). A row only the file declares keeps its file position, after
  # the declared ones.
  declared=$(sed -n '/^LOOP_SHELL_CASES=(/,/^)/p' "$root/$index_rel" |
    grep -oE "[a-z0-9-]+#[A-Za-z0-9]+" | awk -F'#' -v g="$g" '$1 == g')
  in_file=$(ids_of "$root/$cases_dir_rel/$g.sh" | awk -F'#' -v g="$g" '$1 == g')
  { printf '%s\n' "$declared" | grep -v '^$'
    printf '%s\n' "$in_file" | grep -v '^$' | grep -vxF -f <(printf '%s\n' "$declared" | grep -v '^$') || true
  } >> "$tmp/rows"
done

for g in "${want[@]}"; do
  {
    printf '#!/usr/bin/env bash\n'
    printf '# The cases of group `%s`, moved out of `%s` by `%s` (issue #1131).\n' "$g" "$cases_rel" "$0"
    printf '# Sourced by `%s` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the\n' "$cases_rel"
    printf '# cases file carried, and their dispatch arms stay in `%s` because an arm names a function that\n' "$index_rel"
    printf '# still exists.\n'
    printf '#\n'
    printf '# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source\n'
    printf '# (issue #1122), so a row here is a row of the suite and never a second declaration of it.\n'
    printf 'loop_shell_cases() {\n'
    awk -F'#' -v g="$g" '$1 == g { print "  printf '"'"'%s\\n'"'"' '"'"'" $0 "'"'"'" }' "$tmp/rows"
    printf '}\n\n'
    cat "$root/$cases_dir_rel/$g.sh"
  } > "$tmp/$g.body" && mv "$tmp/$g.body" "$root/$cases_dir_rel/$g.sh"
done

cp "$tmp/cases.rem" "$root/$cases_rel" || { printf 'split-cases: cannot rewrite %s\n' "$cases_rel" >&2; restore; exit 1; }

# ── the rows leave the index's declared set; the arms stay ────────────────────────────────────────────────────
if [ -f "$root/$index_rel" ]; then
  awk -v rows="$tmp/rows" '
    BEGIN { while ((getline line < rows) > 0) drop["  '"'"'" line "'"'"'"] = 1 }
    { if ($0 in drop) next; print }
  ' "$root/$index_rel" > "$tmp/index.new" && cp "$tmp/index.new" "$root/$index_rel" \
    || { printf 'split-cases: cannot rewrite %s\n' "$index_rel" >&2; restore; exit 1; }
fi

# ── the new files join LOOP_CASE_FILES, after the cases file ──────────────────────────────────────────────────
current=$(case_files)
for rel in "${new_files[@]}"; do
  case " $current " in *" $rel "*) continue ;; esac
  current="$current $rel"
done
awk -v new="LOOP_CASE_FILES=\"$current\"" '
  BEGIN { done = 0 }
  /^LOOP_CASE_FILES=/ { print new; done = 1; next }
  { print }
  END { if (!done) print new }
' "$conf" > "$tmp/conf.new" && cp "$tmp/conf.new" "$conf" \
  || { printf 'split-cases: cannot rewrite %s\n' "$conf_rel" >&2; restore; exit 1; }

# ── the declaration a file carries, read back from that file (issue #1138) ───────────────────────────────────
# `declared_of` prints the rows a cases file's own `loop_shell_cases` block carries, in file order: the literal
# `printf '%s\n' '<group>#<Name>'` lines between `loop_shell_cases() {` and its closing `}`. The block is read as
# text, not sourced: the real cases file's declaration asks the core for its own list (`loop-cases.sh`, `loop_core
# --cases`), so a source would pay a compile to answer a question about text this run just wrote. The files this
# tool writes carry a literal list, and that list is the reading taken here.
declared_of() {
  awk -v q="'" '
    !inb && /^loop_shell_cases\(\) \{/ { inb = 1; next }
    inb && /^\}/ { inb = 0; next }
    inb && index($0, "printf " q "%s") == 3 {
      if (match($0, /[A-Za-z0-9_]+#[A-Za-z0-9_]+/)) print substr($0, RSTART, RLENGTH)
    }
  ' "$1"
}

# ── the assertion: the ids are the same set, each answers from exactly one file, and each file declares its own ──
ids_after=$(ids_now)
if [ "$ids_before" != "$ids_after" ]; then
  printf 'split-cases: the ids did not survive the move\n' >&2
  printf 'split-cases: before=%s after=%s\n' "$(printf '%s' "$ids_before" | wc -l)" "$(printf '%s' "$ids_after" | wc -l)" >&2
  restore
  exit 1
fi
dup=$(list_now | cut -f1 | sort | uniq -d)
if [ -n "$dup" ]; then
  printf 'split-cases: these ids answer from more than one file: %s\n' "$(printf '%s' "$dup" | tr '\n' ' ')" >&2
  restore
  exit 1
fi
missing=""
for g in "${want[@]}"; do
  for id in $(awk -F'#' -v g="$g" '$1 == g { print $0 }' "$tmp/rows"); do
    list_now | awk -F'\t' -v id="$id" -v f="$cases_dir_rel/$g.sh" '$1 == id && $2 == f { found = 1 } END { exit !found }' \
      || missing="$missing $id"
  done
done
if [ -n "$missing" ]; then
  printf 'split-cases: these ids did not land in the file they were moved to:%s\n' "$missing" >&2
  restore
  exit 1
fi

# Each file this run wrote declares the bodies that file holds, and nothing else: a body the pass carried into a
# file it did not declare, and a row that answers from no body, are both a set the suite cannot select from — the
# failure shape the suite's own declaration check exists to refuse (issue #1138).
for g in "${want[@]}"; do
  rel="$cases_dir_rel/$g.sh"
  declared=$(declared_of "$root/$rel" | sort -u)
  held=$(ids_of "$root/$rel" | sort)
  [ "$declared" = "$held" ] && continue
  printf 'split-cases: %s declares %s row(s) and holds %s body/ies\n' "$rel" \
    "$(printf '%s\n' "$declared" | grep -c .)" "$(printf '%s\n' "$held" | grep -c .)" >&2
  printf 'split-cases: it declares:%s\n' "$(printf '%s\n' "$declared" | sed 's/^/ /' | tr '\n' ' ')" >&2
  printf 'split-cases: it holds:%s\n' "$(printf '%s\n' "$held" | sed 's/^/ /' | tr '\n' ' ')" >&2
  restore
  exit 1
done

printf 'split-cases: moved %s case(s) of %s into %s\n' \
  "$(wc -l < "$tmp/rows")" "${want[*]}" "${new_files[*]}"
printf 'split-cases: LOOP_CASE_FILES=%s\n' "$(case_files)"
printf 'split-cases: %s case id(s) before, %s after\n' \
  "$(printf '%s\n' "$ids_before" | wc -l)" "$(printf '%s\n' "$ids_after" | wc -l)"
exit 0
