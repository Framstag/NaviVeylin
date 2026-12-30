# Gate attribution — item #1814, `fix-a-profile-override-keeps-the-allowlist`

The gate ran once (first process, run=3754275, base `20878f23c7b9ec900581680a2c3e93117c65e6ce`,
tree head=17dbcca2f3fe05ab089fcc18387b17418c887c75). Its verdict line, verbatim from
`app/build/test-results/loop-gate/gate.log` line 671, copied to
`/home/tim/projects/NaviVeylin/.pi/issue-loop/items/1814/gate.log`:

```
LOOP-GATE: tests=327 failures=4 errors=1 (bash tools/check-gate-coverage.sh 16s, tools/issues/tests/issue-tooling-selftest.sh 341s, tools/issues/check-metadata.sh 4s, tools/issues/tests/metadata-mutations.sh --list 4s, bash tools/gen-feature-list.sh --check-classification 11s, tools/check-doc-values.sh 1s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 2s, tools/tests/check-doc-routes-selftest.sh 18s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 10s, tools/tests/check-rule-routes-selftest.sh 13s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 0s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 2s, tools/tests/check-openspec-hygiene-selftest.sh 2s, tools/check-portability.sh 2s, tools/tests/check-portability-selftest.sh 55s, tools/tests/mutate-selftest.sh 1s, tools/mutate.sh --mutations tools/tests/portability-mutations.json 1s) — failing: bash tools/check-gate-coverage.sh tools/tests/check-portability-selftest.sh
```

`tools/loop/gate.sh:1230` appends one name per red step, so the `failing:` tail names **two** steps:

1. `bash tools/check-gate-coverage.sh` — errors=1. XML `bash_tools_check-gate-coverage.sh.xml`
   (this directory and the item directory): `tests="0" failures="0" errors="1" time="16"`, printed
   `LOOP-GATE-COVERAGE: tracked=19595 named=19393 allowlisted=180 unnamed=22` and 22
   `LOOP-GATE-COVERAGE-UNNAMED:` lines (gate.log lines 9–31).
2. `tools/tests/check-portability-selftest.sh` — failures=4. XML
   `tools_tests_check-portability-selftest.sh.xml` (this directory and the item directory):
   `tests="32" failures="4" errors="0" time="55"`, `check-portability-selftest: 4 of 32 cases failed`.
   The four reds (gate.log lines 585–604): `foreign#toolchainRunsEndToEnd`,
   `foreign#emptyGateCommandStillRunsThePhases`, `foreign#baseBranchIsTheFixturesConfiguration`,
   `porting#everyCommandInTheRecipeRuns` — each refusing with
   `loop: slot 2 is above LOOP_SLOTS=1 — raise the key or use a slot it names`, raised in
   `tools/loop/run.sh:108-113` before any project file is read: the slot is inherited from the
   environment (`run.sh:108`, `${LOOP_SLOT:-1}`) and the ceiling from `tools/loop/loop.conf:1447`
   (`LOOP_SLOTS="${LOOP_SLOTS:-2}"` — the observed 1 is the run's environment, not the default).

Both steps carry `LOOP-GATE-BASERED-UNMEASURED` (gate.log lines 33 and 606): no clean tree at the
base existed during the gate, so the base state of both reds is attributed here.

## What this change edits

`git -C <change root> diff --name-only 20878f23c7b9ec900581680a2c3e93117c65e6ce`:

```
guidelines/BacklogTooling.md
openspec/specs/issue-backlog/spec.md
tools/issues/lib.sh
tools/issues/tests/issue-tooling-cases.sh
```

plus the change's own directory `openspec/changes/**`. None of these is read by either failing step:
none is among the 22 unnamed paths, none is in `tools/loop/` or `tools/tests/`, and none is read by
`tools/check-gate-coverage.sh`'s naming inputs (`tools/gate-coverage-allow.txt`, the gate profile's
command list — both unchanged).

## Proof the reds stood at base 20878f23 and stay as measured

(a) Every input of both failing steps is byte-identical between the base and this tree:

```
$ git diff --name-only 20878f23c7b9ec900581680a2c3e93117c65e6ce -- tools/loop tools/tests \
    tools/check-portability.sh tools/check-gate-coverage.sh tools/gate-coverage-allow.txt \
    tools/check-device-attached.sh tools/check-store-metadata.sh tools/gen-layout-table.sh \
    tools/store guidelines openspec/specs
guidelines/BacklogTooling.md
openspec/specs/issue-backlog/spec.md
```

Only the change's own two documents differ; `tools/loop/**`, `tools/tests/**` and every coverage
script/list are at base state.

(b) All 22 unnamed paths the coverage step counted were already tracked (hence unnamed) at base:

```
$ for f in .one-case.out .one-case2.out .s44.txt .s48.txt .s4888.txt .s88.txt \
    .shard-run-1.out .shard-run-2.out .shard-run-3.out .shard-run-3c.out \
    .shard-run-48.out .shard-run-88.out .shard3-declared.txt .shard3-list.txt \
    .shard3-passed.txt tools/check-device-attached.sh tools/check-gate-coverage.sh \
    tools/check-store-metadata.sh tools/gate-coverage-allow.txt tools/gen-layout-table.sh \
    tools/store/link-play-graphics.sh tools/store/publish-automotive-screenshots.sh; do
    git cat-file -e 20878f23c7b9ec900581680a2c3e93117c65e6ce:"$f" && echo "AT-BASE $f"; done
→ AT-BASE <all 22 paths>
```

The change adds no tracked file outside `openspec/changes/**` and renames none, so
`unnamed > 0` holds at the base exactly as it did at head: `bash tools/check-gate-coverage.sh`
was red at base and was measured red after the change.

(c) The portability selftest's four reds depend only on the unchanged `tools/loop` engine and the
gate/run's own slot environment (quote above, gate.log 585–599); with `tools/loop/**`,
`tools/tests/**` and the fixture byte-identical at base (a), the same four cases fail at base. The
gate measured them red on this tree; `tools/check-portability.sh` itself and every
`portability#`/`discovery#`/`preconditions#` case passed (gate.log 548–603).

Neither red is on a path this change edits: attributed to work the change does not touch, waived
with `LOOP-GATE-WAIVED` in the tail report.

XMLs cited here: `bash_tools_check-gate-coverage.sh.xml`, `tools_tests_check-portability-selftest.sh.xml`
(copied from the item's gate record into this `evidence/` directory and present in
`/home/tim/projects/NaviVeylin/.pi/issue-loop/items/1814/`).
