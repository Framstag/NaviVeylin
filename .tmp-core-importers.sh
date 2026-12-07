#!/usr/bin/env bash
# For each symbol of com.naviveylin.core (the 52 root files), which declared rows import it, and of which kind.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
TSV=architecture/structure.tsv
: > /tmp/kind-of-pkg.tsv
awk -F'\t' '!/^#/ && NF>=3 { print $2"\t"$3 }' "$TSV" >> /tmp/kind-of-pkg.tsv
kind_of() { awk -v p="$1" '$1 == p { print $2; exit }' /tmp/kind-of-pkg.tsv; }

grep -rhoE '^import com\.naviveylin\.core\.[A-Za-z_][A-Za-z0-9_]*' --include=*.kt app/src auto/src core/src |
  sed 's/^import //' | sort -u | while read -r sym; do
  name="${sym##*.}"
  [ -f "core/src/main/java/com/naviveylin/core/$name.kt" ] || continue
  echo "## $name"
  grep -rlE "^import com\.naviveylin\.core\.$name\$" --include=*.kt app/src auto/src core/src |
    sed -E 's#^(app|auto|core)/src/(main|test)/java/##; s#/[^/]*$##; s#/#.#g' | sort -u | while read -r pkg; do
      k=$(kind_of "$pkg")
      printf '   %-14s %s\n' "${k:-?}" "$pkg"
    done
done
