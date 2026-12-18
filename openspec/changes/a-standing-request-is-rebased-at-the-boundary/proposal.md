<!-- reconstructed: 2026-12-18 from issue #1459, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A standing request is never rebased: the branch goes conflicting after the next landing and the item stays out of the run for good

## Why

- **Observed** ✗: `rebase_onto_base` has one caller, `open_pull_request` (`tools/loop/leftovers.sh:711`), so a branch is rebased at the moment its request is created and never again. The next landing on the base turns every other request conflicting and it stays conflicting until a person rebases it by hand.

- **Evidence** ⊨: 2026-12-18, this repository — `#1458` merged at 12:12:29Z; the two requests that were `CLEAN` an hour earlier read `#1437 CONFLICTING/DIRTY` and `#1416 CONFLICTING/DIRTY` within the same minute. Earlier the same day `#1451` and `#1416` had each gone `CONFLICTING` for the same reason and been repaired by hand. The pre-screen then excluded `#1432` and `#1115` with `branch … carries

- **The damage is the ceiling** ⊨: `LOOP_MAX_IN_FLIGHT=4` — four standing requests and nothing starts until one lands. A conflicting request cannot land by any route, so each repair a person makes is spent once and the run stops at `stop: 4 pull requests awaiting a merge` again. Measured today: the run stopped at 12:12 and again at 13:12 on that one line, with 290 and 280 minutes of its window uns

- **The mechanism is already present** ⊨: `worktree.sh rebase-onto` owns the branch mechanics, takes a conflicting branch back as `conflict` with its paths named, and `rebase_onto_base` already records `pr-rebase … outcome=rebased|conflict|current` and writes `LOOP-PR-REBASE` into the report. `push_branch` already takes a `--force-with-lease` for a rewritten history. The missing piece is a caller 

- **The change**: an early OpenSpec change is owed rather than named here — the boundary pass in `run.sh`, the re-read of `branch-state` in `prescreen.sh` before the owner's question, the case that fails on HEAD (a conflicting standing request after a landing, asserting `pr-rebase outcome=rebased` and the request re-read as `MERGEABLE`), and the record that the repaired request's gate evidence is 
<!-- fingerprint: 8b0408d8a142cdba992a39cbf353dd717ffd82cf20884d2aca62d6b0ce14b01b -->
<!-- tier: b -->
<!-- change: a-standing-request-is-rebased-at-the-boundary -->


## The reshaping (2026-12-18)

This item was **too wide** for one loop child: the verdict was `too-wide: the item wants splitting into children`, and
the continuation ended at the 200 000-token context bound (`LOOP_ITEM_CONTEXT_MAX`) at 202 863 tokens. It is now a
container for one tier-A child:

- #1470 — the **boundary rebase**: the boundary pass offers each conflicting owner request to `rebase_onto_base`,
  republishes a clean rebase with a lease, and re-reads the forge before the ceiling is counted (`tools/loop/run.sh`,

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1459 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-standing-request-is-rebased-at-the-boundary`.
