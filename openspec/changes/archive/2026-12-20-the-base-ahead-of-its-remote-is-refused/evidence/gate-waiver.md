# Gate waiver — item #1463, phase F (tail), gate run 2570256

Gate line:

    tests=956 failures=0 errors=1 — failing: tools/loop/tests/loop-selftest.sh --from-git b493e054c735e984457ca6d13ab9d4f5314cee2b --tier fast

## The one clause waived

The failing step executed no case (`tests="0"`, `errors="1"`, `time="50"`): it is the base-red
measurement step, refused before any case ran by two host/run conditions this change does not touch —
not a red on the change's paths.

Evidence, from `gate-xml/gate-run-2570256.log` (copy of `app/build/test-results/loop-gate/gate.log`,
run 2570256):

- line 10–11 — `loop-selftest: set estimated: 207 of 314 case(s) carry no figure … projection 3593.41 s at 2 worker(s)` then
  `LOOP-SELFTEST-SET: a projection of 3593.41 s at 2 worker(s) over the 3000 s bound — 314 case(s) … the same selection at 16 worker(s) is 449.17 s — raise LOOP_SELFTEST_SET_MAX_SECONDS to run it`
  (`tools/loop/tests/loop-selftest.sh:1498`, `exit 2`). The gate's own 4-step pool
  (`gate-pool: 4 steps start together — at most 4 in flight`, line 6) left 2 workers under load;
  the same selection fits the bound at ≥8 workers. `tools/loop/loop.conf:669-671` already records that
  this very step reddens engine items' gates for bound/load reasons.
- line 13 — `LOOP-GATE-BASERED-UNMEASURED:tools/loop/tests/loop-selftest.sh --from-git b493e054c735e984457ca6d13ab9d4f5314cee2b --tier fast — no clean tree at b493e054c735 to measure it in, so its red stays with the item`
  — the designed fallback of `tools/loop/gate.sh:755-764`: neither tree stands at the base
  (main moved / worktree carries work / detached worktree add failed). A run git-state condition,
  written by the gate itself as attribution.

## What proves this is not this change

- The whole gate carries `failures=0`; every executed case passed. The change's own case ran green
  inside this gate: `PASS run#theBaseAheadOfItsRemoteIsRefused` (27 s, run 2570256) —
  `gate-xml/tools_loop_tests_loop-selftest.sh_--case_run#theBaseAheadOfItsRemoteIsRefused-run2570256.xml`.
- The identical 314-case fast-tier selection executed green five times over this change's earlier
  attempts, in this archive's `gate-xml/`:
  `--from-git 56b4b219… tests=314 failures=0 errors=0 time=515`,
  `b43d8cc2… time=471`, `c61b1914… time=379`, `d2636fd8… time=590`, `f3b95160… time=375`.
  The current step's error carries `tests=0` — no case failed against the change.
- Red-at-base of the change's own test stays carried by this change's own proof:
  `red-on-HEAD.xml` — `tests=1 failures=1`, run `2026-12-23T04:54:53Z`.

## Cited copies (this directory)

- `gate-xml/tools_loop_tests_loop-selftest.sh_--from-git_b493e054c735e984457ca6d13ab9d4f5314.xml` — the failing step as the gate recorded it
- `gate-xml/gate-run-2570256.log` — this gate's log, carrying the `LOOP-GATE:` line and both refusal lines
- `gate-xml/tools_loop_tests_loop-selftest.sh_--case_run#theBaseAheadOfItsRemoteIsRefused-run2570256.xml` — the change's case, PASS
- `red-on-HEAD.xml`, `red-on-HEAD.log` — red-at-base proof of `run#theBaseAheadOfItsRemoteIsRefused`

Same copies sit in the item's evidence directory
`/home/tim/projects/NaviVeylin/.pi/issue-loop/items/1463` (`gate-final.log`, `gate-xml/…`, `red-on-HEAD.*`).
