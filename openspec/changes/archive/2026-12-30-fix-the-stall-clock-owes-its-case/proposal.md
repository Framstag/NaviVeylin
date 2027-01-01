# The stall clock owes its case

## Why

Issue **#1844**. A child's stall clock read one thing: the mtime of the child's own stream. A worker's poll is
`sleep 600; tail …` — one call every ten minutes, each writing the stream inside the recorded window — so the clock
never reached its bound however long the poll ran, and only the wall-clock cap ended such a child:

- `#1790` (epic `#1789`) was cut at `exceeded 2700 s`, its event stream ending on `sleep 600; tail -n 25 …` repeated
  three times, its own thinking saying *"Gate still running (gradle tests). Need poll again sleep ~600."*;
- `#1813` and `#1815` the same way that morning, `#1551` before them.

**The mechanism is fixed on this base.** Commit `e9fb4a066` ("fix: the stall clock reads the worktree, not only the
stream", PR #1847) reads the worktree as well as the stream (`tools/loop/child.sh:542-549`), and its own message says
what it left: *"The guard's own case is owed and tracked by #1844."* Nothing in the tree proves it:
`./tools/look.sh 'ASleepDoesNotRefreshTheStallClock'` finds no case, and the guard's arithmetic was inline in the wait
loop, so no case could read it.

**Root cause**: the stall clock's two clocks — the stream's mtime and the worktree's own progress — were compared
inside the wait loop and never expressed as a reader, so the invariant that a sleep-shaped call must not refresh the
clock had no case and no mutation to keep it.

**The red case**: `child#ASleepDoesNotRefreshTheStallClock` — a child whose only events are sleep-shaped calls is idle
for the recorded bound and is ended by the guard, while a child whose calls change the worktree keeps running past it.
On the pre-fix arithmetic the same reading answers `0` — the child looks alive — and the case is red; on this base it is
green (`evidence/green-after-fix.log`), and the mutation `1844.1` restores the pre-fix arithmetic and the case goes red
again (`evidence/red-on-HEAD.log`).

**The owning requirement**: the loop's own contract, `openspec/specs/agent-issue-loop/spec.md`. **The owning guideline
section**: `guidelines/Backlog.md`, section 7b ("What an item costs, and the bounds on it").

LOOP-ROUTE: guidelines/Backlog.md §7b

## What changes

- `tools/loop/child.sh` gains one reader, `child_stall_idle <now> <stream mtime> <last progress>`, and the wait loop
  reads it instead of comparing the two clocks in place.
- `tools/loop/tests/cases/child.sh` gains the case, declared in `loop_shell_cases` and armed in
  `tools/loop/tests/loop-case-index.sh`.
- `tools/loop/tests/loop-mutations.sh` gains the record `1844.1`, which restores the pre-fix arithmetic and expects the
  case to fail.
- `openspec/changes/fix-the-stall-clock-owes-its-case/specs/agent-issue-loop/spec.md` adds the requirement the case
  proves, with its scenario and the case's name.

## The repairs this diff owes, because the gate's own checks refused them

Each of these was red on the base before this change, and each is named by the check that refused it:

- `tools/check-case-names.sh` refused the group `child` as unclaimed (the loop suite's row now claims it) and two
  shipped `**Case**:` lines naming a case the #1826 change renamed (they now name the case that exists).
- `tools/gen-feature-list.sh --check-classification` refused the capability `route-poi-label`, which the open change
  `the-passed-place-becomes-a-map-label` introduces (`tools/feature-list/specs.json` now classifies it).
- `tools/check-gate-coverage.sh` refused 22 paths: the scratch output two earlier items committed by mistake
  (`.one-case.out`, `.s*.txt`, `.shard*`) and six tools no glob of this profile reaches (named in
  `tools/gate-coverage-allow.txt`, each with its reason).
- `tools/loop/tests/loop-mutations.sh --check` refused the record `892.1`, whose expression named `run.sh`'s old bound
  (repaired against the current one).

surface: 1 case added, 1 mutation added, 1 reader added, 1 delta added, 2 bounds restated, 5 pre-existing repairs — the
census is `./tools/look.sh 'LOOP_CHILD_STALL_MAX_SECONDS|child-stall-ended|stall_cap'` (8 matches in 4 files:
`tools/loop/child.sh` 5, `tools/loop/loop.conf` 1, `tools/loop/events.tsv` 1, `tools/loop/prompts/worker.md` 1) and
`./tools/look.sh 'ASleepDoesNotRefreshTheStallClock'` (no match: the case does not exist yet).
