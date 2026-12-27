# #1496 gate attribution (tail, phase F) — verdict: closed over a red tally, waived below

Gate: run once by the gate child, never re-run by the tail. Result quoted verbatim
from the run's handover (identical to `gate.log`'s closing `LOOP-GATE:` line):

```
tests=978 failures=1 errors=1 (tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach 46s, bash tools/check-gate-coverage.sh 14s, tools/loop/tests/loop-selftest.sh --from-git 42ff9c8115f224a77f4bd34b7c8bd53b8dcf8bc7 --tier fast 29s, bash tools/loop/tests/loop-mutations.sh --check 12s, tools/loop/tests/loop-mutations-selftest.sh 66s, bash tools/gen-feature-list.sh --check-classification 10s, tools/check-doc-values.sh 1s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 3s, tools/tests/check-doc-routes-selftest.sh 17s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 1s, tools/check-rule-routes.sh 9s, tools/tests/check-rule-routes-selftest.sh 12s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 1s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 2s, tools/tests/check-openspec-hygiene-selftest.sh 2s, tools/check-portability.sh 2s, tools/tests/check-portability-selftest.sh 85s, tools/tests/mutate-selftest.sh 1s, tools/mutate.sh --mutations tools/tests/portability-mutations.json --list 0s, tools/issues/tests/issue-tooling-selftest.sh 304s, tools/mutate.sh --mutations tools/issues/tests/status-mutations.json --list 1s, tools/mutate.sh --mutations tools/issues/tests/create-mutations.json --list 0s, tools/mutate.sh --mutations tools/issues/tests/close-mutations.json --list 1s, tools/mutate.sh --mutations tools/issues/tests/duplicates-mutations.json --list 1s, tools/mutate.sh --mutations tools/issues/tests/decision-question-mutations.json --list 0s) — failing: tools/loop/tests/loop-selftest.sh --from-git 42ff9c8115f224a77f4bd34b7c8bd53b8dcf8bc7 --tier fast tools/loop/tests/loop-mutations-selftest.sh — base-red: bash tools/check-gate-coverage.sh:1, tools/loop/tests/loop-mutations-selftest.sh:1, tools/tests/check-rule-routes-selftest.sh:5, tools/tests/check-portability-selftest.sh:4, tools/issues/tests/issue-tooling-selftest.sh:1
```

Five of the gate's red steps were already subtracted by the gate itself as base-red
(check-gate-coverage:1, rule-routes-selftest:5, portability-selftest:4,
issue-tooling-selftest:1, and one shared case of loop-mutations-selftest). Two charges
remain: `failures=1` and `errors=1`. Both are waived with the single clause below; the
waived suite string is the gate's own `failing:` section verbatim.

## The waived clause (carried as LOOP-GATE-WAIVED in the tail report)

LOOP-GATE-WAIVED: both steps the gate names as failing are red to work this change does not touch: (A) tools/loop/tests/loop-mutations-selftest.sh — its two failing cases are recorded on clean base trees measured without this change (base-red-cache for 5643bf9 and e79a8648: "an unnoticed mutation exits non-zero: expected [1] got [0]" exact, "and it says the case did not notice: expected [did not notice the mutation] in [loop-mutations: scratch …" the same assertion modulo the random scratch path), the gate subtracted the exact-shared one as its own base-red:1 and the scratch-path twin is the whole charge (failures=1); (B) tools/loop/tests/loop-selftest.sh --from-git 42ff9c8115f224a77f4bd34b7c8bd53b8dcf8bc7 --tier fast — its tests=0 errors=1 is the LOOP-SELFTEST-SET projection refusal (28590.98 s at 2 worker(s) over the 3000 s bound) driven by cost-table unpricing from other work's landed commits (#1749's 732-file merge at 2026-12-26 23:18 +0100 and #1493's 08916524e ten loop files at 2026-12-27 04:27 +0100 moved the index blobs that selftest_path_id digests, tools/loop/tests/loop-selftest.sh:1374 — 143 of 325 unpriced at this item's cut-gate before #1493, 188 after), while this change's seven edits are unstaged worktree state no index-blob digest can see (git status: seven ` M` lines) and the gate's own LOOP-GATE-BASERED-PAID records the run's earlier measurement try on 42ff9c81 (tools/loop/gate.sh:858-860)

LOOP-GATE-WAIVED-SUITE: tools/loop/tests/loop-selftest.sh --from-git 42ff9c8115f224a77f4bd34b7c8bd53b8dcf8bc7 --tier fast tools/loop/tests/loop-mutations-selftest.sh

## Charge A — loop-mutations-selftest.sh: failures=1 (2 failed, 1 shared, 1 charged)

Tally: `tools_loop_tests_loop-mutations-selftest.sh.xml` — `tests="52" failures="2"
errors="0"`. Failing output (gate.log:35-36):

```
FAIL an unnoticed mutation exits non-zero: expected [1] got [0]
FAIL and it says the case did not notice: expected [did not notice the mutation] in [loop-mutations: scratch /home/tim/projects/NaviVeylin/.pi/tmp-run/loop-mutations.NJjyU6
```

The run's base-red record for this step (measured in the clean tree at the base —
tools/loop/gate.sh:735-739, `base_tree()`: "one that is clean and at the base commit …
otherwise the repository's main worktree, which is where the run keeps the base branch
checked out"; the item's changes live only in .pi/worktrees/loop) carries BOTH case
texts, copied beside this file as:

- `tools_loop_tests_loop-mutations-selftest.sh-5643bf9ceaa79d3a865771cdb1d69548dc3afb54.json`
  (measured 2026-12-27 01:03 +0100): scratch `loop-mutations.RXu0Z9`
- `tools_loop_tests_loop-mutations-selftest.sh-e79a8648f8505266acc7a761c6f7c51cf76d0d9b.json`
  (measured 2026-12-27 04:14 +0100): scratch `loop-mutations.ttdB7A`

Both bases predate this change's gate; both trees exclude the change. Case 1's text is
byte-identical to the gate's → shared → the gate's `base-red:1`. Case 2 differs only in
the random scratch directory embedded in the assertion message (`NJjyU6` vs
`ttdB7A`/`RXu0Z9`) → not shared by string match → the whole `failures=1` charge. The
same two FAILs and the same `RESTORE-FAILED probe-stays-green report#headerAndTableShape`
symptom also printed in this item's earlier gate attempt (cut-gate.log:36-43,
2026-12-27T01:26:49Z) — red before, red after, same text. This change neither caused nor
could have caused them: they are recorded on trees that do not contain it.

## Charge B — loop-selftest.sh --from-git … --tier fast: errors=1 (tests=0, no case ran)

Tally: `tools_loop_tests_loop-selftest.sh_--from-git_42ff9c8115f224a77f4bd34b7c8bd53b8dc.xml`
— `tests="0" failures="0" errors="1"`. The step refused before running a single case
(gate.log:23-25):

```
loop-selftest: set estimated: 188 of 325 case(s) carry no figure, counted at the dearest case of their group — projection 28590.98 s at 2 worker(s), ceiling 3000 s (…)
LOOP-SELFTEST-SET: a projection of 28590.98 s at 2 worker(s) over the 3000 s bound — 325 case(s), dearest: state#secondRunRefusesWithExit5=1800.02 s, state#aRefusedRunLeavesTheLiveStateAlone=1800.02 s, mutation#aSetOverItsBudgetIsRefused=480.75 s; the same selection at 16 worker(s) is 3573.87 s — raise LOOP_SELFTEST_SET_MAX_SECONDS to run it
```

Why the red is not this change's:

1. A case carries no figure when its recorded cost digest no longer matches
   `selftest_path_id` of its `# files:` inputs — "A tracked path is the blob its index
   entry already names" (tools/loop/tests/loop-selftest.sh:1374-1377). This change's
   seven modified files are **unstaged** (`git status --porcelain`: seven ` M` lines) and
   the archive directory is untracked — no index blob moved because of this change, so
   its edits unprice zero tracked-path cases. The 188 figureless rows exist with or
   without it.
2. The unpricing came from other work's landed commits, which DO move index blobs:
   - `65927e0d…5643bf9` (#1749 merge, 2026-12-26 23:18 +0100): 732 files including
     guidelines/*, openspec/specs/agent-issue-loop/spec.md and 65+ tools/ paths
     (tools/loop/layout.tsv, leftovers.sh, run.sh, loop.conf, tests/cases/* …);
   - `08916524e` (#1493, 2026-12-27 04:27 +0100): guidelines/Backlog.recipes.md,
     openspec/specs/agent-issue-loop/spec.md, tools/loop/close-arm.sh, events.tsv,
     layout.tsv, run.sh, shared.tsv, tests/cases/run-9.sh, loop-case-index.sh,
     loop-mutations.sh — ten loop files this change also edits, now committed under it.
3. The onset fits those landings, not this change. This item's earlier attempt still
   measured the step green-on-pricing: base-red caches for bases … through 65927e0d
   (2026-12-26 00:48 +0100) hold case NAMES — the 318-325-case selection ran to
   completion (e.g. `…_--from-git_1971db54…_--tier_fast-1971db54….json`, selection
   "318 case(s) selected"). The first refusal is this item's cut-gate, after #1749
   (cut-gate.log:24-25, 2026-12-27T01:26:49Z): "143 of 325 … projection 4057.19 s at
   2 worker(s) … LOOP-SELFTEST-SET: a projection of 4057.19 s … over the 3000 s bound".
   #1493 then moved ten more loop files → 188 figureless and the state-group dearests
   of 1800.02 s → 28590.98 s at this gate.
4. The engine itself attributes the step: `LOOP-GATE-BASERED-PAID` (gate.log:26) —
   tools/loop/gate.sh:858-860 — the run already measured or tried to measure this step
   on 42ff9c81 (issue #1290: a measurement that overran or was ended with its round gave
   no answer, so the attempt is noted and a later gate measures nothing and says so).
   No base record exists to subtract, so the charge stands as bookkeeping; the clause
   above names what the tree proves instead.
5. The change edits neither loop-selftest.sh, nor the costs table
   (`.pi/issue-loop/selftest-costs.tsv`), nor loop.conf — only its selection derives
   from the change's paths, and the refusal's driver is the table, whose state belongs
   to the landings in (2). This refusal family is a known engine pathology:
   tools/loop/tests/loop-selftest.sh:1361-1366 (issue #1150) — "a gate started with no
   figures at all … measured on the night of 2026-12-01, two items died on a
   `--from-git` step that overran its 1 800 s bound".

## Test results cited here, copied beside this file (and in the item directory)

- `tools_loop_tests_loop-selftest.sh_--from-git_42ff9c8115f224a77f4bd34b7c8bd53b8dc.xml` — the refused step's tally
- `tools_loop_tests_loop-mutations-selftest.sh.xml` — the failing selftest's tally
- `tools_loop_tests_loop-mutations-selftest.sh-5643bf9….json`, `…-e79a8648….json` — base-red records (charge A proof)
- `tools_loop_tests_loop-selftest.sh_--from-git_1971db54….json` — the step running its selection before the refusals (charge B proof)
- `gate.log` — this gate's full log (closing LOOP-GATE line quoted above)
- `gate-cut.log` — the earlier attempt's gate log (143/325, 4057.19 s onset quote)

No gate step was re-run for this report; every line above was read from these files.
