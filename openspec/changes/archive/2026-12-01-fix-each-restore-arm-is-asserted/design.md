# Design — each arm of the restore is asserted

## D1 One case, three assertion blocks, no production file

`restore_project_difference` (`tools/loop/leftovers.sh:517`) is already correct; what is missing is a case that
would notice if an arm went away. The case `run#childWriteOutsideTheWorktreeIsNoted` already runs one whole run and
reads its item's `worker-report.md`, its three patches and the tree the run left, so the three arms are asserted
where the fixture already stands. `tools/loop/tests/loop-mutations.sh` mutates the arms; each mutation is run against
this case as the falsification, and no row is added to the versioned set because the change adds no invariant the
set does not already carry.

## D2 The KEPT arm is a tracked path whose own directory refuses the write

The restore fails on a path `git checkout --` cannot write: the round removes the tracked `caller/demo-theirs.txt`
and makes `caller/` read-only (`chmod a-w`). `git checkout --` then refuses (`unable to create file … Keine
Berechtigung`, exit 255), the loop has already appended the path to `restored`, and `now=$(project_state)` still reads
` D caller/demo-theirs.txt` — so the clause is `LOOP-OUTSIDE-WRITE-KEPT:  D caller/demo-theirs.txt`, deterministically,
with no window.

A plain deletion is not the shape the arm exists for: the round's own checkout puts a deleted or a rewritten path
back, and the case's tree assertion below reads exactly that of `demo-owned.txt` and `demo-tail.txt`, the paths the
other rounds wrote. So the fixture makes the failure one the checkout cannot repair — the read-only directory above —
and `chmod a-w` is what keeps the clause ` D caller/demo-theirs.txt` rather than a clean tree.

The unrestorable path does stay deleted, so the kept patch is checked against HEAD's own copy (`git archive | tar`
into a scratch tree, `git apply --check` there) rather than against the tree the run left: the patch deletes that path,
and a `--check` on the tree the restore could not repair reads the restore's remainder as a defect of the patch. And
because the loop names the path in `restored`, the `LOOP-OUTSIDE-WRITE-RESTORED:` line carries it, so the landing step
still merges over a recorded difference and the item still closes (issue #862, #1124).

## D3 The NOT-OURS arm is the phase that follows

The first round cannot leave a path the caller had already changed and still close its item — the pre-flight
(`tools/loop/run.sh`) refuses a dirty project tree before the run starts. The shape that exists in a live run is the
round that *follows* one whose restore could not finish: the review round's own start reading carries
` D demo-theirs.txt`, its kept patch names that path, and the restore names it
`LOOP-OUTSIDE-WRITE-NOT-OURS:` and leaves it where it stands. That is asserted on the review round's own transcript
(`reviewer-report-1.md`), which is what the arm's printer writes to.

## D4 The patch arm is a write under the gitignored change records

`demo-owned.txt` is visible to both status readings, so it cannot tell the patch's path list from the readings'.
The round's write of `openspec/changes/demo/x.md` is under the profile's record directory: `git status` never names
it, the patch's ignored walk does (`tools/loop/leftovers.sh:296`), and the restore takes it back only because the
path list came from the patch. The assertion is therefore two facts on the worker's transcript and the tree: the
`LOOP-OUTSIDE-WRITE-RESTORED:` line names that path, and the path is gone.

## Blast radius and rollback

One case body in `tools/loop/tests/cases/run-3.sh`, one tracked fixture file created in the throwaway project and
three writes in the stub action. No production file, no prompt, no configuration value. Rollback is `git checkout --
tools/loop/tests/cases/run-3.sh`, which restores the case byte for byte.

## Alternatives eliminated

- **Calling `restore_project_difference` directly from the case.** The suite drives the real scripts and stubs only
  the agent, the tracker and the clock (D13, `tools/loop/tests/loop-selftest.sh:4-7`); a case that sources
  `leftovers.sh` and calls the function would prove the function and not the round, and it would leave the
  `LOOP-OUTSIDE-WRITE-RESTORED:` half — `tools/loop/child.sh:694`'s call — unmeasured.
- **A background writer that re-writes the path while the restore runs.** That is the arm's other live shape, but the
  window is the few milliseconds between `git checkout --` and `now=$(project_state)`; the suite already records a
  peer-write case whose write-once-and-wait missed the window in 1 of 40 runs
  (`run#aPeerWriteWhileAChildStandsDoesNotDecideTheItem`, issue #274). A case that is flaky in 1 of 40 is the red case
  the next round has to re-diagnose.
- **A path outside the root.** `project_state` reads `git status` inside the root and the patch walk is taken of the
  root, so no reading can name one; the arm is unreachable from a run rather than unexercised, and the item says that
  is the change's business, not this item's.
