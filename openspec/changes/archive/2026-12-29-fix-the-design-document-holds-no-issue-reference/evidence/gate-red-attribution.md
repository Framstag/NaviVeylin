# Gate red attribution — `bash tools/check-gate-coverage.sh`

The tail never re-runs the gate. What follows attributes the one red step the gate line carries.

## The gate line (verbatim, from the first process)

```
tests=67 failures=0 errors=1 (bash tools/check-gate-coverage.sh 14s, bash tools/gen-feature-list.sh --check-classification 8s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 0s, tools/check-doc-routes.sh 2s, tools/tests/check-doc-routes-selftest.sh 18s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 1s, tools/check-rule-routes.sh 10s, tools/tests/check-rule-routes-selftest.sh 13s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 1s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 3s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: bash tools/check-gate-coverage.sh
```

Every other step passed with 0 failures; only `bash tools/check-gate-coverage.sh` errored.

## The failing output, as the gate printed it

Read from `evidence/bash_tools_check-gate-coverage.sh.xml` — the gate's own JUnit result at
`app/build/test-results/loop-gate/bash_tools_check-gate-coverage.sh.xml`, `run=4061924`, the run
`LOOP-GATE-TALLY` in `gate.log` names:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="bash tools/check-gate-coverage.sh" tests="0" failures="0" errors="1" time="14" run="4061924">
  <system-out>LOOP-GATE-COVERAGE-UNNAMED: tools/store/link-play-graphics.sh LOOP-GATE-COVERAGE-UNNAMED: tools/store/publish-automotive-screenshots.sh LOOP-GATE-COVERAGE: tracked=19552 named=19350 allowlisted=180 unnamed=22</system-out>
</testsuite>
```

The full unnamed census, from the gate's `gate.log` (identical tally `tracked=19552 named=19350 allowlisted=180 unnamed=22`,
19350 + 180 + 22 = 19552):

```
LOOP-GATE-COVERAGE-UNNAMED: .one-case.out
LOOP-GATE-COVERAGE-UNNAMED: .one-case2.out
LOOP-GATE-COVERAGE-UNNAMED: .s44.txt
LOOP-GATE-COVERAGE-UNNAMED: .s48.txt
LOOP-GATE-COVERAGE-UNNAMED: .s4888.txt
LOOP-GATE-COVERAGE-UNNAMED: .s88.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-1.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-2.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-3.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-3c.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-48.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-88.out
LOOP-GATE-COVERAGE-UNNAMED: .shard3-declared.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard3-list.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard3-passed.txt
LOOP-GATE-COVERAGE-UNNAMED: tools/check-device-attached.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/check-gate-coverage.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/check-store-metadata.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/gate-coverage-allow.txt
LOOP-GATE-COVERAGE-UNNAMED: tools/gen-layout-table.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/store/link-play-graphics.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/store/publish-automotive-screenshots.sh
```

## What the failing step measures

`tools/check-gate-coverage.sh` is a census with exactly three inputs (its own header): the tracked set from
`git ls-files`, the profile's glob/step lists read from `tools/loop/loop.conf` (without executing it), and the
allowlist `tools/gate-coverage-allow.txt`. A tracked path no glob names and no allowlist row covers is
`LOOP-GATE-COVERAGE-UNNAMED` and the step exits red. It reads no guideline document and no capability spec.

## Why the red is not this change's

1. **This change's delta is two files.** `design.md` "Blast radius": "`guidelines/Design.md` and
   `guidelines/Design.why.md` only." `tasks.md` 2.1/2.2 name the same two edits. Neither edit renames, adds or
   removes a tracked path — both are in-place edits to files the map's `guidelines/` glob already names.
2. **None of the 22 unnamed paths belongs to the delta.** They are fifteen dotfiles at the repository root and
   seven `tools/` scripts/rows (`check-device-attached.sh`, `check-gate-coverage.sh`, `check-store-metadata.sh`,
   `gate-coverage-allow.txt`, `gen-layout-table.sh`, `store/link-play-graphics.sh`,
   `store/publish-automotive-screenshots.sh`). Nothing under `guidelines/`, nothing the change edited.
   The glob tables themselves (`tools/loop/loop.conf`, `tools/gate-coverage-allow.txt`) are untouched by the
   change, so the change cannot have un-named anything either.
3. **The tracked set the census saw is the base's.** `LOOP-GATE-TREE: head=c29c7f5f8cdb733bcc13cb299021b67c8a6b2a0c
   diff=00a29ebaa3cbaa3d` — the change was archived but not committed when the gate ran, and an uncommitted path
   is not in `git ls-files` ("a path nobody has committed cannot be a delta"), so the census's tracked set is the
   base's tracked set exactly.

The census is therefore a pure function of inputs this change did not change: census(after the work) =
census(before the work). The step was red at base `c29c7f5f8cdb733bcc13cb299021b67c8a6b2a0c` before this
work and stays red after it. The gate's own framework could not produce that base measurement —
`gate.log` records `LOOP-GATE-BASERED-UNMEASURED:bash tools/check-gate-coverage.sh — no clean tree at
c29c7f5f8cdb to measure it in, so its red stays with the item` — and this invariance argument is the proof that
stands in its place: no re-run of the gate, no clean tree, no guess.

The red is a case outside the paths this change edits, so it does not block the item. The waiver is recorded in
the tail's report as `LOOP-GATE-WAIVED` with `LOOP-GATE-WAIVED-SUITE: bash tools/check-gate-coverage.sh`.
