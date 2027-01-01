# The two reds the gate counted against this item, and their repair

The gate of `fc31dd5e7` ended `LOOP-GATE: tests=1497 failures=1 errors=2` with
`— failing: bash tools/check-gate-coverage.sh tools/check-doc-values.sh tools/tests/check-doc-values-selftest.sh`.
Neither step is this change's delta, and neither was attributed to the base: the gate printed
`LOOP-GATE-BASERED-UNMEASURED:<step> — no clean tree at b3463bb971fa to measure it in, so its red stays with the
item`. A red that stays with the item blocks the item, so this round repairs both rather than handing the item back
a third time.

## `tools/check-doc-values.sh` — the tail's turn bound had drifted

    LOOP-CHILD-TURNS-MAX: worker-tail prose 65 config 120 — the guideline states a figure the profile does not record,
    so the bound a run applies is not the one a reader is given

`tools/loop/loop.conf:303` records `LOOP_CHILD_TURNS_MAX_WORKER_TAIL=120` (raised 65 → 120 on 2026-12-31, the reason
and the measurement beside it in that file's own comment); `guidelines/Backlog.recipes.md:690` still stated 65. The
mismatch is base's — `git show b3463bb:tools/loop/loop.conf` carries `=120` and the same doc row carries 65 — so this
is `599ef7ac6`'s debt, not this change's.

Repair: the row states 120 and the measurement that set it, in the profile's own terms. Result:

    LOOP-CHILD-TURNS-MAX: 6 roles, prose matches config      (tools/check-doc-values.sh, exit 0)
    check-doc-values-selftest: all 5 cases passed

## `tools/check-gate-coverage.sh` — a tracked hook no glob names

    LOOP-GATE-COVERAGE-UNNAMED: .githooks/pre-push
    LOOP-GATE-COVERAGE: tracked=19804 named=19601 allowlisted=202 unnamed=1

`103fe3845` (issue #1879) added `.githooks/pre-push` and no `tools/gate-coverage-allow.txt` row names it; no case
names it either, and `git ls-files` counts it because it is tracked. Git runs the hook on a push; no step of this
profile runs it. Repair: one exact allowlist row stating why it is ungated. Result:

    LOOP-GATE-COVERAGE: tracked=19804 named=19601 allowlisted=203 unnamed=0      (exit 0)

## What this round did not do

The archived change's own delta, its cases, its mutation record and its evidence are unchanged: `child_stall_idle`
still reads the two clocks (`tools/loop/child.sh:76-85`) and the wait loop still calls it
(`tools/loop/child.sh:562`); `child#ASleepDoesNotRefreshTheStallClock` is still the case and `1844.1` the mutation. The
plan's first line `tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` is `PASS` on
this tree.
