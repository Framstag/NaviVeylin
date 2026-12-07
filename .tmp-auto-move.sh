#!/usr/bin/env bash
# THROWAWAY (change package-structure-completion, group 4): one `:core` slice of the blob split.
#
#   .tmp-auto-move.sh <row> <file.kt>…   move files into com.naviveylin.auto.<row> and repair every import
#
# The repair has two halves. A fully-qualified reference (`com.naviveylin.auto.X`, in an import or inline) is
# rewritten from the symbol→package map, which is built from every `core/**` source — so a slice needs no
# knowledge of the slices before it. The same-package references that became cross-package ones are found by the
# Kotlin compiler itself: the slice compiles, every `Unresolved reference: X` is resolved against the map, and
# the import it needs is added; the loop repeats until the compile reports nothing new. A guess is never inserted,
# which is why the pass costs a few compiles instead of a token scan that cannot tell a call from a member.
set -u
SRC=auto/src/main/java/com/naviveylin/auto
SRCTEST=auto/src/test/java/com/naviveylin/auto
NEWROWS='com.naviveylin.auto.host|com.naviveylin.auto.render|com.naviveylin.auto.surface|com.naviveylin.auto.map|com.naviveylin.auto.navigation|com.naviveylin.auto.search|com.naviveylin.auto.favourites|com.naviveylin.auto.details|com.naviveylin.auto.addressbook|com.naviveylin.auto.settings'
COMPILE_TASK=${COMPILE_TASK:-:auto:compileDebugKotlin}

decls_of() {
  awk '
    {
      line = $0
      if (line ~ /^[[:space:]]/) next   # a member is never imported
      if (line ~ /^[[:space:]]*(private|protected)[[:space:]]/) next
      if (match(line, /^[A-Za-z ]*(class|interface|object|typealias)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/)) {
        s = substr(line, RSTART, RLENGTH); sub(/^.*[[:space:]]/, "", s); print s; next
      }
      if (match(line, /^[A-Za-z ]*fun[[:space:]]*(<[^>]*>[[:space:]]*)?([A-Za-z_][A-Za-z0-9_.<>,?]*\.)?[A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(/)) {
        s = substr(line, RSTART, RLENGTH); sub(/[[:space:]]*\($/, "", s); sub(/^.*[.[:space:]]/, "", s); print s; next
      }
      if (match(line, /^[A-Za-z ]*(val|var)[[:space:]]+([A-Za-z_][A-Za-z0-9_.<>,?]*\.)?[A-Za-z_][A-Za-z0-9_]*/)) {
        s = substr(line, RSTART, RLENGTH); sub(/^.*[.[:space:]]/, "", s); print s; next
      }
    }
  ' "$1"
}

symbol_map() {
  local f pkg
  # The test tree is in the map too: the car suite's shared helpers (`testCarContext`, `MainDispatcherRule`,
  # `StepFixtures`) are test sources, so a moved test that calls one has to find it the same way it finds a
  # production class.
  for f in $(find "$SRC" "$SRCTEST" -name '*.kt' | sort); do
    pkg=$(sed -n 's/^package \(.*\)$/\1/p' "$f" | head -1)
    decls_of "$f" | while read -r n; do printf '%s\t%s\n' "$n" "$pkg"; done
  done
}

kotlin_files() { find app/src auto/src core/src -name '*.kt' 2>/dev/null | sort; }
pkg_of() { sed -n 's/^package \(.*\)$/\1/p' "$1" | head -1; }

# The stale fully-qualified references: the symbol moved, so `com.naviveylin.auto.X` must name its new package.
rewrite_fqn() {
  local f
  awk -F'\t' -v rows="$NEWROWS" '
    BEGIN { n = split(rows, r, "|"); for (i = 1; i <= n; i++) want[r[i]] = 1 }
    want[$2] { printf "s/com\\.naviveylin\\.auto\\.%s\\b/%s.%s/g\n", $1, $2, $1 }
  ' "$MAP" | sort -u > /tmp/fqn.sed
  [ -s /tmp/fqn.sed ] || return 0
  for f in $(kotlin_files); do
    grep -q 'com\.naviveylin\.auto\.' "$f" || continue
    sed -i -f /tmp/fqn.sed "$f"
  done
}

# Add `import <pkg>.<name>` to one file, after its last import (or its package line). Exit 0 when the import was
# inserted, 1 when the file already carries it, so the loop can tell a round that changed something from one that
# did not.
add_import() {
  local file="$1" name="$2" pkg="$3" last
  grep -qE "^import ([A-Za-z0-9_.]*\.)?$name$" "$file" && return 1
  last=$(grep -n '^import ' "$file" | tail -1 | cut -d: -f1)
  [ -n "$last" ] || last=$(grep -n '^package ' "$file" | head -1 | cut -d: -f1)
  printf 'import %s.%s\n' "$pkg" "$name" > /tmp/one.$$
  sed -i "${last}r /tmp/one.$$" "$file"
  rm -f /tmp/one.$$
  return 0
}

# Delete every import line the compiler rejects. A `val` or a `fun` a class owns is a member, never an import,
# and a cascade can name one; this pass removes what the map should never have offered. Lines go in descending
# order inside one file, because deleting one shifts the next.
prune_round() {
  local out err file removed=0 lines
  out=$(./gradlew "$COMPILE_TASK" --offline --rerun 2>&1)
  err=$(printf '%s\n' "$out" | grep -E '^e: file://.*Unresolved reference')
  [ -n "$err" ] || { echo 0; return 0; }
  for file in $(printf '%s\n' "$err" | sed -E 's|^e: file://([^:]*):.*|\1|' | sort -u); do
    lines=$(printf '%s\n' "$err" | grep -F "file://$file:" | sed -E 's|^e: file://[^:]*:([0-9]+):.*|\1|' | sort -rn -u)
    for lineno in $lines; do
      sed -n "${lineno}p" "$file" | grep -q '^import ' || continue
      sed -i "${lineno}d" "$file" && removed=$((removed + 1))
    done
  done
  echo "$removed"
}

# `R` is generated, not a source file, so the map does not hold it and the add pass cannot see it: a file that
# sits in `com.naviveylin.auto` resolves the module's resource class by package, and a move out of that package
# has to carry the import. This pass adds it to the row's own files.
r_pass() {
  local row="$1" f added=0
  for f in "$SRC/$row"/*.kt "$SRCTEST/$row"/*.kt; do
    [ -f "$f" ] || continue
    grep -q '\bR\.' "$f" || continue
    grep -q '^import com\.naviveylin\.auto\.R$' "$f" && continue
    add_import "$f" R com.naviveylin.auto && added=$((added + 1))
  done
  echo "$added"
}

# Compile, and resolve every unresolved reference the compiler names. Returns the number of imports added.
# A name the map does not hold is a cascade of an earlier error (`id` and `fx` under an unresolved type), not a
# symbol that needs an import, so it is passed over.
compile_round() {
  local out err file name pkg candidates added=0
  out=$(./gradlew "$COMPILE_TASK" --offline --rerun 2>&1)
  err=$(printf '%s\n' "$out" | grep -E '^e: file://.*Unresolved reference')
  [ -n "$err" ] || { printf '%s\n' "$out" | grep -E '^(e|w): file://' | grep -v 'Unresolved reference' | head -5 >&2; echo 0; return 0; }
  while IFS= read -r line; do
    file=$(printf '%s' "$line" | sed -E 's|^e: file://([^:]*):.*|\1|')
    name=$(printf '%s' "$line" | sed -E "s/.*Unresolved reference:? *'?([A-Za-z_][A-Za-z0-9_]*)'?.*/\1/")
    [ -n "$file" ] && [ -n "$name" ] || continue
    candidates=$(awk -F'\t' -v n="$name" '$1 == n { print $2 }' "$MAP" | sort -u | grep -v "^$(pkg_of "$file")$")
    [ -n "$candidates" ] || continue
    if [ "$(printf '%s\n' "$candidates" | grep -c .)" != 1 ]; then
      echo "AMBIGUOUS $name in $file: $(printf '%s ' $candidates)" >&2
      continue
    fi
    add_import "$file" "$name" "$candidates" && added=$((added + 1))
  done <<<"$err"
  echo "$added"
}

case "${1:---help}" in
  --help|"")
    sed -n '2,12p' "$0"; exit 0
    ;;
  --repair)
    # The loop alone, for a tree whose files have already moved.
    MAP=$(mktemp)
    symbol_map > "$MAP"
    # Alternate: the compiler names what is missing, then what it refuses. A round that changes nothing ends it.
    for round in 1 2 3 4 5; do
      changed=0
      for COMPILE_TASK in :auto:compileDebugKotlin :auto:compileDebugUnitTestKotlin; do
        n=$(compile_round); m=$(prune_round)
        echo "round $round $COMPILE_TASK: $n import(s) added, $m removed"
        changed=$((changed + n + m))
      done
      [ "$changed" = 0 ] && break
    done
    for row in ${NEWROWS//|/ }; do
      short=${row##*.}
      echo "R pass $short: $(r_pass "$short") import(s) added"
    done
    rm -f "$MAP"
    ;;
  *)
    row="$1"; shift
    mkdir -p "$SRC/$row"
    for f in "$@"; do
      git mv "$SRC/$f" "$SRC/$row/$f" || { echo "move failed: $f" >&2; exit 1; }
      sed -i "s/^package com\.naviveylin\.auto$/package com.naviveylin.auto.$row/" "$SRC/$row/$f"
    done
    MAP=$(mktemp)
    symbol_map > "$MAP"
    rewrite_fqn
    for round in 1 2 3 4 5; do
      changed=0
      for COMPILE_TASK in :auto:compileDebugKotlin :auto:compileDebugUnitTestKotlin; do
        n=$(compile_round); m=$(prune_round)
        echo "round $round $COMPILE_TASK: $n import(s) added, $m removed"
        changed=$((changed + n + m))
      done
      [ "$changed" = 0 ] && break
    done
    echo "R pass: $(r_pass "$row") import(s) added"
    # A second pass: the first one's last round can compile against a state the daemon had already cached, so
    # the loop is run once more after the resource-class import is in. It costs two compiles and it is what
    # caught the slice that reported "0 added" and still failed.
    for round in 1 2 3 4 5 6 7 8; do
      changed=0
      for COMPILE_TASK in :auto:compileDebugKotlin :auto:compileDebugUnitTestKotlin; do
        n=$(compile_round); m=$(prune_round)
        echo "verify round $round $COMPILE_TASK: $n import(s) added, $m removed"
        changed=$((changed + n + m))
      done
      [ "$changed" = 0 ] && break
    done
    echo "R pass: $(r_pass "$row") import(s) added"
    rm -f "$MAP" /tmp/fqn.sed
    echo "moved $# file(s) into com.naviveylin.auto.$row"
    ;;
esac
