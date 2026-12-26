# Proposal — a clean start takes its own dirt back

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Root cause.** `restore_project_difference` (`tools/loop/leftovers.sh`) decided a path was the caller's from the
*round's* own start reading. A path a phase of this run had left dirty was therefore the caller's for every phase
after the one that failed to restore it: the next round read the path as already changed, named it under
`LOOP-OUTSIDE-WRITE-NOT-OURS:` and left it standing. Measured 2026-12-25: 27 items were cut at their landing over
` M openspec/specs/agent-issue-loop/spec.md` — a stale child's downgrade of the slot requirement — because no phase
would take it back.

**Evidence, verified against the tree (issue #1511).** The dirstate at the run's start is now kept
(`loop_start_tree_file`), and `restore_project_difference` reads it: a path the run's own start found *clean* can
only have been written by a phase of this run, so a phase that meets it takes it back. A path the run's own start
found *dirty* is the caller's and stays, exactly as before. The red arm is
`leftovers#aCleanStartTakesItsOwnLeftoverDirtBack` (`tools/loop/tests/cases/land.sh`).

**The second half, and why it is in this change.** The retry the rule introduces is silent when it fails. The
`LOOP-OUTSIDE-WRITE-KEPT:` line is printed from what the round's two readings differ by, and a path already dirty
when the round began is in both readings — so the very path the rule exists for is taken back, cannot be put back,
and is named nowhere. `run#childWriteOutsideTheWorktreeIsNoted` reads exactly that: its caller-owned path is clean
at the run's start, a round removes it and makes its directory read-only, and the round that follows meets it. The
rounds now name the remainder, which is the line a person repairs from.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` requirement "The restore names what
it could not take back" owns the restore's paths and arms; `guidelines/Backlog.recipes.md` section 7a carries the
paragraph.

**The single fix.** `restore_project_difference` clears the caller-ownership of a path the run's start found clean
and, for a path it then cannot put back, prints the path under `LOOP-OUTSIDE-WRITE-KEPT:` from the round's own
before reading.
