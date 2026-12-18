<!-- reconstructed: 2026-12-18 from issue #1159, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The mutation pass works its red records one at a time, so a 486-record pass costs hours: one engine copy per worker makes it ~40 min

## Why

**Observed** ✗: `tools/loop/tests/loop-mutations.sh` declares 486 records, and a record is one mutated run of its case plus one green run of the same case. Both are worked strictly one after another, because `apply_mutation` writes into `$engine/$rel` — the single tree the case then reads — so two records cannot be in flight at once. The green half was halved on 2026-12-02 (`f80c1558`: deferred to

**Measured** ⊨: 2026-12-02 on the loaded host, a pass stopped deliberately at record 30 of 486 after 9.2 min (~18 s per record) → **~2.4 h projected**; at six workers, 486 × 18 s is ≈ **40 min**. `docs/2026-12-02-loop-suite-legs-baseline.md` carries the leg table and the cost of the pass beside it.

**The suite does not forbid the concurrency** ℹ: `tools/loop/tests/loop-selftest.sh` takes no repository lock for one named `--case` (`selftest_runs_one_named_case`), and that shape was measured with the loop idle — four cheap cases started together, 4/4 in 2 s wall; then `state#secondRunRefusesWithExit5` (20 s), `worktree#refusesWhenMainAdvanced` and `worktree#oneBranchPerItemOffTheBase`, 3/3 in 

**The plan** ➜ `openspec/changes/the-mutation-pass-runs-its-reds-in-parallel`: one engine copy per worker, `--red-jobs`, output in declaration order, a worker's death as its record's failure, and the engine the caller named proven byte-identical at the end. Seven tasks, four spec scenarios, three records and two suite cases are named there; the design's decisions are the five questions this item c

**Bound it does not claim** ℹ: it does not change what a record proves, the record set, `--check`, or the green half; it does not pool the *suite's* own cases (that pool exists and is not this one).

**Cost** ℹ: one harness rewritten in place, one selftest extended, two cases, three records, and the full pass as the change's own proof.
<!-- fingerprint: 2d414a5367d0c90f7695b3815debc902069ed7c0e199066ba45a01492fd6e07d -->
<!-- tier: b -->
<!-- change: the-mutation-pass-runs-its-reds-in-parallel -->

<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=e3356cdbd14450396ae9ba44788486eb618d25be47973e7f69cfef31f09858a7 at=2026-12-04 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1159 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-mutation-pass-runs-its-reds-in-parallel`.
