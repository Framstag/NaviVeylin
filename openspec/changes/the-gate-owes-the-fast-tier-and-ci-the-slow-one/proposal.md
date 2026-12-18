<!-- reconstructed: 2026-12-18 from issue #1401, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The gate runs a suite whose slow tier is 1.8x its own step bound, so every engine item's gate is ended at the bound

## Why

- **Observed** ✗: an item's gate runs a suite selection it cannot finish. The step is bounded at 3 000 s (`LOOP_GATE_STEP_MAX_SECONDS`), and the selection costs 6 900 s, of which one group is 5 412 s. The gate ends the step at its bound and charges the item an error for the ending, so an engine item's gate is red before its change is read.

- **Evidence** ⊨: per-group wall clock from the loop's own gate logs (16-vCPU host, 2026-12-15): `run` 185 cases 5 412.59 s · `prompt` 22 cases 635.06 s · `prescreen` 44 cases 325.44 s · `report` 47 cases 308.65 s · `worktree` 30 cases 245.37 s · everything else under 20 s. Two items that day paid it and were both recorded `blocked`: #1391 and #943, each `gate: loop-selftest.sh --from-git … — 3000

- **Why the cases are slow** ⊨: they assert waits. A `run#` case starts a real run and asserts a heartbeat interval, a child's deadline, a poll's cadence or a review round's bound; the wall clock is the thing under test. Average 29 s per `run#` case, and no fixture sharing or wider pool shortens it.

- **Why every engine item pays it** ⊨: `loop_case_core_files` (`tools/loop/tests/loop-cases.sh:53`) names `lib.sh`, `loop.conf`, the case index, the cases file and the suite itself, so a delta to any of them owes all 689 cases. The per-case narrowing of #917 cannot reach those.

- **The asymmetry** ⊨: CI runs the same suite in three parallel jobs (`Loop self-test (rest)`, `(run)`, `(tooling)`) on a clean runner and passes. The suite is affordable where it is paid in parallel and unaffordable where the item pays it serially — and today the item pays it, is ended at its bound, and then pays the base-red measurement a second time.

- **The gap is not measurement** ⊨: the figures are recorded (`loop.conf` #766, #946, #1146, #1155). Nothing decides which tier a gate owes and which tier CI owes.

- **The change**: `openspec/changes/the-gate-owes-the-fast-tier-and-ci-the-slow-one/` — the tier declared in `tools/tooling.json`, `--tier fast|slow|all` in the suite, the gate and its base-red measurement on the fast tier, the pipeline on the slow one, the closure naming the tier it did not verify, and the projection pricing the tier it is about to run (which is how #1398's gap lands here).
<!-- fingerprint: 61dcafd3be86709e1229c5f9ce16d7947bea620c54fcce154483a7fd021d2740 -->
<!-- tier: b -->
<!-- change: the-gate-owes-the-fast-tier-and-ci-the-slow-one -->

<!-- prio: band=p3 score=4 sev=2 reach=1 conf=2 occ=1 basis=6be9202264f6a6329cfac255fedd930ef46f63f320243b169d81cd9e3b2bec0f at=2026-12-15 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1401 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-gate-owes-the-fast-tier-and-ci-the-slow-one`.
