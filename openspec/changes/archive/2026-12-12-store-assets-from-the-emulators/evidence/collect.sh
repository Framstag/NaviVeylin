#!/usr/bin/env bash
# The change's evidence: the gate over the committed set, the suite, and the revert-check the tasks owe.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." || exit 1
ev=openspec/changes/store-assets-from-the-emulators/evidence
mkdir -p "$ev"

echo "== the gate over the committed set =="
bash tools/check-store-assets.sh > "$ev/gate-committed-set.log" 2>&1
echo "exit=$?" >> "$ev/gate-committed-set.log"
cat "$ev/gate-committed-set.log"

echo "== the suite =="
bash tools/store/tests/store-selftest.sh > "$ev/selftest.log" 2>&1
echo "exit=$?" >> "$ev/selftest.log"
tail -2 "$ev/selftest.log"

echo "== revert-check: the size comparison, mutated =="
cp tools/check-store-assets.sh /tmp/check-store-assets.sh.bak
# The invariant this case guards is the comparison of a frame's own size against its slot's. Mutating that comparison
# to `false` leaves every other rule in place, so a case that still passes is a case that never read the line.
perl -0pi -e 's/if \[ "\$w" != "\$ew" \] \|\| \[ "\$h" != "\$eh" \]; then/if false; then/' tools/check-store-assets.sh
{
  echo "# mutated: the wrong-size comparison in tools/check-store-assets.sh is now 'if false'"
  grep -n 'if false; then' tools/check-store-assets.sh | head -1
  bash tools/store/tests/store-selftest.sh --case 'store#aFrameOfTheWrongSizeIsRefused'
  echo "exit=$?"
} > "$ev/revert-check-red.log" 2>&1
tail -6 "$ev/revert-check-red.log"

cp /tmp/check-store-assets.sh.bak tools/check-store-assets.sh
{
  echo "# restored"
  bash tools/store/tests/store-selftest.sh
  echo "exit=$?"
} > "$ev/revert-check-green.log" 2>&1
tail -2 "$ev/revert-check-green.log"

echo "== the capture logs =="
for f in .pi/logs/store/capture-tablet*.log; do
  [ -f "$f" ] || continue
  cp "$f" "$ev/$(basename "$f")"
done
ls "$ev"
