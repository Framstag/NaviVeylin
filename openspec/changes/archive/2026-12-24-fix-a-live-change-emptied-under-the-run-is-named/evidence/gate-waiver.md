# Gate waiver — item #1530 (phase F)

The gate passed 990 of 991 tallies with one failing step. That step is attributed here, per the tail
worker's rule: a failing step the change does not touch, proven red before this work and staying red
after it, does not block.

## The gate line (verbatim; item copy: `.pi/issue-loop/items/1530/scratch/gateline.txt`, also below)

LOOP-GATE: tests=990 failures=1 errors=0 (tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach 45s, bash tools/check-gate-coverage.sh 14s, tools/loop/tests/loop-selftest.sh --from-git 1b4e33de2a0e61da40a4c8497b05639a36433d20 --tier fast 29s, bash tools/loop/tests/loop-mutations.sh --check 12s, tools/loop/tests/loop-mutations-selftest.sh 64s, bash tools/gen-feature-list.sh --check-classification 10s, tools/check-doc-values.sh 1s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 2s, tools/tests/check-doc-routes-selftest.sh 17s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 9s, tools/tests/check-rule-routes-selftest.sh 12s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 0s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 2s, tools/tests/check-openspec-hygiene-selftest.sh 2s, tools/check-portability.sh 2s, tools/tests/check-portability-selftest.sh 77s, tools/tests/mutate-selftest.sh 1s, tools/mutate.sh --mutations tools/tests/portability-mutations.json --list 0s, tools/issues/tests/issue-tooling-selftest.sh 295s, tools/mutate.sh --mutations tools/issues/tests/status-mutations.json --list 1s, tools/mutate.sh --mutations tools/issues/tests/create-mutations.json --list 1s, tools/mutate.sh --mutations tools/issues/tests/close-mutations.json --list 0s, tools/mutate.sh --mutations tools/issues/tests/duplicates-mutations.json --list 0s, tools/mutate.sh --mutations tools/issues/tests/decision-question-mutations.json --list 0s) — failing: tools/loop/tests/loop-mutations-selftest.sh — base-red: bash tools/check-gate-coverage.sh:1, tools/loop/tests/loop-selftest.sh --from-git 1b4e33de2a0e61da40a4c8497b05639a36433d20 --tier fast:1, tools/loop/tests/loop-mutations-selftest.sh:1, tools/tests/check-portability-selftest.sh:2

## The failing step, and its result copy

`tools/loop/tests/loop-mutations-selftest.sh` failed 2/52 — "the mutation harness does not hold its
own guards". The failing cases (gate child's closing answer, `.pi/issue-loop/items/1530/worker-tail-report-gate-output.txt`
lines 204–206): `an unnoticed mutation exits non-zero`, `RESTORE-FAILED probe-stays-green
report#headerAndTableShape`.

Result copy: `evidence/tools_loop_tests_loop-mutations-selftest.sh.xml`
(tests=52 failures=2 errors=0 time=64 run=297870 — the 64 s the gate line carries).
Item copy: `.pi/issue-loop/items/1530/tools_loop_tests_loop-mutations-selftest.sh.xml`.

## What proves it was red BEFORE this work

`.pi/issue-loop/base-red.log`, section `# 2026-12-28T18:07:33Z — tools/loop/tests/loop-mutations-selftest.sh on 1b4e33de2a0e,
gate exit 1`, with `LOOP-GATE-TREE: head=1b4e33de2a0e61da40a4c8497b05639a36433d20 diff=e3b0c44298fc1c14`
— an empty diff, so the base was measured without this change — records the identical failures:

- `FAIL an unnoticed mutation exits non-zero: expected [1] got [0]`
- `FAIL and it says the case did not notice: expected [did not notice the mutation] in [loop-mutations: scratch …ugg7vc`
- `RESTORE-FAILED probe-stays-green report#headerAndTableShape stayed red after the restore`

The gate line's own `base-red:` field carries the same conclusion: `tools/loop/tests/loop-mutations-selftest.sh:1`.

## What proves it stays red AFTER this work

This gate's tally: `failures=1`, `failing: tools/loop/tests/loop-mutations-selftest.sh`, same failing
cases, result XML copied above.

## Why the change does not touch it

The change edits `tools/loop/prescreen-arm.sh`, `tools/loop/events.tsv`, `tools/loop/layout.tsv`,
`tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh`, record `1530.1` in
`tools/loop/tests/loop-mutations.sh` and `guidelines/Backlog.recipes.md` §7d (see `tasks.md`). The
failing assertions are the harness's own synthetic probe guards — the `report#headerAndTableShape`
stays-green probe on a throwaway copy of the engine — which record `1530.1` does not participate in;
the same cases fail on the pristine base. The change's own case `run#aChangeEmptiedUnderTheRunIsNamed`
passed inside this gate, and its red-on-HEAD proof is `evidence/red-on-HEAD.xml`
(tests=1 failures=1, run 2026-12-25T08:42:00Z).

## The waived clause

- `LOOP-GATE-WAIVED`: the clause quoted in the tail report.
- `LOOP-GATE-WAIVED-SUITE`: `tools/loop/tests/loop-mutations-selftest.sh`
