#!/usr/bin/env bash
# Roll the four modules' JUnit XML up into one artifact so the tallies this change quotes travel with it.
# The source is the gate run's own output, `*/build/test-results/TEST-*.xml`, summed suite by suite.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd) || exit 1
# The project root, found rather than counted: the change directory sits one level deeper once it is archived.
root="$here"
while [ ! -f "$root/settings.gradle.kts" ] && [ "$root" != "/" ]; do root=$(dirname "$root"); done
cd "$root" || exit 1

# The artifact lands beside this script, so the roll-up survives the archive's move of the change directory.
out="$here/junit-totals.xml"

{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo '<!-- Roll-up of the gate run, produced by evidence/tally.sh over */build/test-results/TEST-*.xml. -->'
  echo '<testsuites name="naviveylin-gate-rollup">'
} > "$out"

total_t=0 total_f=0 total_e=0 total_s=0 total_n=0
for m in app auto core architecture; do
  d="$m/build/test-results"
  [ -d "$d" ] || continue
  read -r n t f e s <<<"$(find "$d" -name 'TEST-*.xml' -print0 | xargs -0 awk '
    /<testsuite / {
      for (i = 1; i <= NF; i++) {
        if ($i ~ /^tests=/)    { gsub(/[^0-9]/, "", $i); t += $i }
        if ($i ~ /^failures=/) { gsub(/[^0-9]/, "", $i); f += $i }
        if ($i ~ /^errors=/)   { gsub(/[^0-9]/, "", $i); e += $i }
        if ($i ~ /^skipped=/)  { gsub(/[^0-9]/, "", $i); s += $i }
      }
      n++
    }
    END { printf "%d %d %d %d %d\n", n, t, f, e, s }')"
  printf '  <testsuite name="%s" suites="%s" tests="%s" failures="%s" errors="%s" skipped="%s"/>\n' \
    "$m" "$n" "$t" "$f" "$e" "$s" >> "$out"
  total_n=$((total_n + n)); total_t=$((total_t + t)); total_f=$((total_f + f))
  total_e=$((total_e + e)); total_s=$((total_s + s))
done

printf '  <testsuite name="total" suites="%s" tests="%s" failures="%s" errors="%s" skipped="%s"/>\n' \
  "$total_n" "$total_t" "$total_f" "$total_e" "$total_s" >> "$out"
echo '</testsuites>' >> "$out"

cat "$out"
