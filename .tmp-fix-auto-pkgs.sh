#!/usr/bin/env bash
# THROWAWAY (change package-structure-completion, group 5): the test move's package line.
#
# `.tmp-auto-tests.sh` moved the 110 flat `:auto` test files with `git mv` but its `sed` pattern still
# named the `:core` package, so every moved file kept `package com.naviveylin.auto`. This sets each file's
# package to the row directory it now sits in, drops the same-package imports the repair pass had added
# while the package line was still the module root's, and rewrites the one classpath assertion that names
# a facade class by its fully qualified name.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

for d in auto/src/test/java/com/naviveylin/auto/*/; do
  row=$(basename "$d")
  for f in "$d"*.kt; do
    [ -f "$f" ] || continue
    sed -i "s/^package com\.naviveylin\.auto$/package com.naviveylin.auto.$row/" "$f"
    sed -i "/^import com\.naviveylin\.auto\.$row\./d" "$f"
  done
done

f=auto/src/test/java/com/naviveylin/auto/navigation/CalculationNoticeDwellTest.kt
sed -i 's|com\.naviveylin\.auto\.NavigationSessionSeamsKt|com.naviveylin.auto.navigation.NavigationSessionSeamsKt|g' "$f"

bad=0
for f in auto/src/test/java/com/naviveylin/auto/*/*.kt; do
  d=$(basename "$(dirname "$f")")
  p=$(sed -n 's/^package //p' "$f" | head -1)
  [ "$p" = "com.naviveylin.auto.$d" ] || { echo "STILL $f -> $p"; bad=$((bad + 1)); }
done
echo "package lines wrong: $bad"
