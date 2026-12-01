# Proposal — each arm of the restore is asserted

## Why

`restore_project_difference` (`tools/loop/leftovers.sh:517`) prints three lines a reader and the landing step act
on, and the case `run#childWriteOutsideTheWorktreeIsNoted` asserts only the last of them:

- `LOOP-OUTSIDE-WRITE-NOT-OURS:` (`tools/loop/leftovers.sh:570`) is printed for a path the caller had already changed
  before the round began and is read by nothing in the suite — the parent item's reviewer recorded it
  (`reviewer-report-1.md`, line 76, of #1124).
- `LOOP-OUTSIDE-WRITE-KEPT:` (`tools/loop/leftovers.sh:563`) is printed for what the tree still reads as a difference
  after the restore, and returns 1 from the function. No case reads it.
- The patch arm — `paths` taken from the round's kept patch (`tools/loop/leftovers.sh:528`) rather than from the two
  status readings — was unreachable when #1124 landed because #1092 had not yet made `outside_write_patch_of`
  (`tools/loop/leftovers.sh:268`) run on every phase; it has since (`tools/loop/child.sh:682`), and no case asserts
  that a path only the patch names is restored.

The condition holds in the tree today: `./tools/look.sh 'LOOP-OUTSIDE-WRITE-NOT-OURS|LOOP-OUTSIDE-WRITE-KEPT'` names
the two printers in `tools/loop/leftovers.sh` and no case file, and `git show HEAD:tools/loop/tests/cases/run-3.sh`
carries `LOOP-OUTSIDE-WRITE-RESTORED:` alone (line 3400).

Root cause: the case the item names asserts the restore's aggregate effect (a clean tree, one `RESTORED` line) and
not its three branches, so a change that deleted either named arm, or the patch arm's source, would leave the suite
green.

Owning requirement: `agent-issue-loop`, "The restore names what it could not take back" (added by this change; the
behaviour it states lives in the requirement "Each item is worked by a fresh process, reviewed by a different one",
scenario "A difference the run cannot attribute does not decide the item").

Owning guideline section:

LOOP-ROUTE: guidelines/BuildGate.md §2a

## What Changes

Test sources only — `tools/loop/tests/cases/run-3.sh`, one case, three assertion blocks and the fixture bytes that
drive them:

1. the round removes a tracked file of the caller's and makes its own directory read-only, so `git checkout --`
   cannot put it back: the remainder is named `LOOP-OUTSIDE-WRITE-KEPT:`;
2. the round that follows finds that path in its own start reading, names it `LOOP-OUTSIDE-WRITE-NOT-OURS:` and
   leaves it standing;
3. the round writes a path under the gitignored change records, which the two status readings cannot name: the
   `LOOP-OUTSIDE-WRITE-RESTORED:` line names it and the path is gone from the tree.

No production file changes. If an arm had turned out unreachable rather than unexercised, the case says so and the
arm would be another change's business; the patch arm is reachable and all three are exercised here.

Surface, counted before the plan: `./tools/look.sh 'LOOP-OUTSIDE-WRITE'` names `tools/loop/leftovers.sh` (6 matches)
and `tools/loop/tests/cases/run-3.sh` (9), and `./tools/look.sh 'LOOP-OUTSIDE-WRITE-NOT-OURS|LOOP-OUTSIDE-WRITE-KEPT'`
names `tools/loop/leftovers.sh` (2 matches) and no case file at all; the delta is 1 case extended, 0 cases added, 0
fixtures realigned — `run#childWriteOutsideTheWorktreeIsNoted` only.

## Impact

- Capability: `agent-issue-loop` (one added requirement, one scenario, one case).
- Gate: `tools/loop/**` is the loop's own suite — `tools/loop/tests/loop-selftest.sh`.
- No production code, no prompt, no configuration value moves.
