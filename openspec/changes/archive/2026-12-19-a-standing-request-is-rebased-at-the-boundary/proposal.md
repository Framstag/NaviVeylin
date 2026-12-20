<!-- reconstructed: 2026-12-18 from issue #1459, reshaped 2026-12-19 from the split children (#1481 → #1497 and the #1483 decision) -->
<!-- change: a-standing-request-is-rebased-at-the-boundary -->

# A conflicting standing request is rebased at the item boundary before the ceiling is read

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `rebase_onto_base` had one caller — `open_pull_request`
(`tools/loop/leftovers.sh:711`) — so a branch was rebased only when its request was created. The item boundary in
`tools/loop/run.sh:1060` called `poll.sh` then `loop_state tick`, which reads the open-request count and the
in-flight ceiling (`tools/loop/core/Tick.java`), and never touched a standing branch. A landing on the base therefore
left every other open request `CONFLICTING`; a conflicting request cannot land, the ceiling stayed saturated, and
the item waited for a person to rebase its branch by hand. The pre-screen asked the owner the branch question for a
branch that a rebase answers because nothing offered it to the rebase before the branch-state read
(`tools/loop/prescreen.sh`).

**Evidence, verified against the tree.** On base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` the guard
`run#aConflictingStandingRequestIsRebasedAtTheBoundary` fails with `the boundary offered the conflicting standing
request to the rebase: expected 'rebased', got ''` — `evidence/red-on-HEAD.log`,
`evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-19T20:24:39Z`). `tools/look.sh
'rebase_conflicting_requests|rebase_onto_base|pr-rebase|CONFLICTING' --path tools/loop` shows the sole
`rebase_onto_base` call at request creation and no boundary caller. After the change the same case passes
(`evidence/after-change.log`, `evidence/after-change.xml`, `XML tests=1 failures=0`) and the folded #1483 case
`prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` passes
(`evidence/prescreen-case.log`, `evidence/prescreen-case.xml`, `XML tests=1 failures=0`).

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop run's boundary
behaviour; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph this
change adds.

**Recorded decision.** The owner's answer on #1483 (`tools/scratch/answer-1483-decision.txt`) chose A: fold the
pre-screen branch-state pass into #1497 and retire #1483. This change therefore also calls the pass in
`tools/loop/prescreen.sh` before the candidate list, under the write guard, so the pre-screen's branch-state read
happens after a conflicting branch has had its chance at the rebase.

**Surface counted before the plan.**
surface: 2 cases added, 2 index rows and arms added, 1 mutation row added, 4 engine files edited (`leftovers.sh`,
`worktree.sh`, `prescreen.sh`, `run.sh`), 1 shared-name row added, 7 layout rows realigned, 1 guideline section
updated — `tools/look.sh 'rebase_conflicting_requests|rebase_onto_base|pr-rebase|CONFLICTING' --path tools/loop`
(`LOOK: 25 matches in 10 files` on the changed tree).
