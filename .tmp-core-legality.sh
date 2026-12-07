#!/usr/bin/env bash
# THROWAWAY: pre-flight for the `:core` split — does the planned partition break a layer rule?
#
# The rules are LayerRules.ALL's, over the tree as it will stand when all six rows have landed: a `concept` row
# imports nothing of ours from another package, a `port` row imports `concept` only, and a `feature` row imports
# neither another `feature` nor a `platform`/`shell` row. A reference is a name used in the file's text outside a
# comment, an import line and the file's own declaration.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CORE=core/src/main/java/com/naviveylin/core

cat > /tmp/newrows.tsv <<'EOF'
com.naviveylin.core.port	port
com.naviveylin.core.geometry	concept
com.naviveylin.core.follow	concept
com.naviveylin.core.guidance	concept
com.naviveylin.core.diagnostics	concept
com.naviveylin.core.runtime	platform
EOF

# file -> the package it will sit in once the split has landed.
awk -F'\t' '{ printf "%s\tcom.naviveylin.core.%s\n", $1, $2 }' .tmp-core-partition.tsv > /tmp/moved.tsv

# package -> kind, over the six new rows and the declaration.
cat /tmp/newrows.tsv > /tmp/pkgkind.tsv
awk -F'\t' '!/^#/ && NF >= 3 { printf "%s\t%s\n", $2, $3 }' architecture/structure.tsv >> /tmp/pkgkind.tsv

# symbol -> package, over every `core/**` source, with the moved files at their planned package.
: > /tmp/sym.tsv
for f in $(find "$CORE" -name '*.kt' | sort); do
  pkg=$(awk -F'\t' -v b="$(basename "$f")" '$1 == b { print $2; exit }' /tmp/moved.tsv)
  [ -n "$pkg" ] || pkg=$(sed -n 's/^package \(.*\)$/\1/p' "$f" | head -1)
  awk -v p="$pkg" '
    {
      line = $0
      if (line ~ /^[[:space:]]*(private|protected)[[:space:]]/) next
      if (match(line, /^[A-Za-z ]*(class|interface|object|typealias)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/)) {
        s = substr(line, RSTART, RLENGTH); sub(/^.*[[:space:]]/, "", s); print s "\t" p; next
      }
      if (match(line, /^[A-Za-z ]*fun[[:space:]]*(<[^>]*>[[:space:]]*)?([A-Za-z_][A-Za-z0-9_.<>,?]*\.)?[A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(/)) {
        s = substr(line, RSTART, RLENGTH); sub(/[[:space:]]*\($/, "", s); sub(/^.*[.[:space:]]/, "", s); print s "\t" p; next
      }
      if (match(line, /^[A-Za-z ]*(val|var)[[:space:]]+([A-Za-z_][A-Za-z0-9_.<>,?]*\.)?[A-Za-z_][A-Za-z0-9_]*/)) {
        s = substr(line, RSTART, RLENGTH); sub(/^.*[.[:space:]]/, "", s); print s "\t" p; next
      }
    }
  ' "$f" >> /tmp/sym.tsv
done

: > /tmp/findings.tsv
for f in $(find app/src auto/src core/src -name '*.kt' | sort); do
  own=$(awk -F'\t' -v b="$(basename "$f")" '$1 == b { print $2; exit }' /tmp/moved.tsv)
  [ -n "$own" ] || own=$(sed -n 's/^package \(.*\)$/\1/p' "$f" | head -1)
  [ -n "$own" ] || continue
  kind=$(awk -F'\t' -v p="$own" '$1 == p { print $2; exit }' /tmp/pkgkind.tsv)
  case "$kind" in concept|port|feature) ;; *) continue ;; esac
  ids=$(awk '
    BEGIN { block = 0 }
    {
      line = $0
      if (block) { if (line ~ /\*\//) { sub(/^.*\*\//, "", line); block = 0 } else next }
      while (line ~ /\/\*/) {
        pre = line; sub(/\/\*.*$/, "", pre)
        rest = line; sub(/^.*\/\*/, "", rest)
        if (rest ~ /\*\//) { sub(/^[^*]*\*\//, "", rest); line = pre " " rest }
        else { line = pre; block = 1; break }
      }
      sub(/\/\/.*$/, "", line)
      if (line ~ /^[[:space:]]*(import|package)[[:space:]]/) next
      print line
    }
  ' "$f" | grep -oE '[A-Za-z_][A-Za-z0-9_]*' | sort -u)
  awk -F'\t' -v own="$own" -v kind="$kind" -v file="$f" -v ids="$ids" '
    BEGIN {
      n = split(ids, a, "\n"); for (i = 1; i <= n; i++) id[a[i]] = 1
      while ((getline line < "/tmp/pkgkind.tsv") > 0) { split(line, t, "\t"); k[t[1]] = t[2] }
    }
    {
      sym = $1; pkg = $2
      if (pkg == own || !(sym in id)) next
      if (pkg !~ /^com\.naviveylin\./) next
      sk = k[pkg]
      if (kind == "concept") printf "concept-imports-ours\t%s\t%s -> %s.%s (%s)\n", file, kind, pkg, sym, sk
      else if (kind == "port" && sk != "concept") printf "port-imports-only-concept\t%s\t%s -> %s.%s (%s)\n", file, kind, pkg, sym, sk
      else if (kind == "feature" && (sk == "feature" || sk == "platform" || sk == "shell")) printf "feature-imports-%s\t%s\t%s -> %s.%s\n", sk, file, kind, pkg, sym
    }
  ' /tmp/sym.tsv
done | sort -u > /tmp/findings.tsv
echo "candidate findings: $(wc -l < /tmp/findings.tsv)"
cut -f1 /tmp/findings.tsv | sort | uniq -c | sort -rn
echo "--- the concept/port rows' own edges:"
awk -F'\t' '$1 == "concept-imports-ours" || $1 == "port-imports-only-concept"' /tmp/findings.tsv | cut -c1-170
