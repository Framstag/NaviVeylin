# Fix: a commit the project's own hook refused is named, and its tree read as uncommitted

## Why

The run makes one commit of an item's work — `end-item` (`tools/loop/worktree.sh:506`) — and threw its status away:
`bash "$LOOP_DIR/worktree.sh" end-item "$issue" "$slug" >/dev/null 2>&1 || true` (the line it replaced on the base
commit `5cb1649`, `tools/loop/run.sh:1611`). The line after it recorded `end-item returned — HEAD ${head_now:0:12}
(base ${base:0:12})` whether the commit landed or died, so a commit the project's own `pre-commit` hook refused read
exactly like a tree that had nothing to commit, and every arm below went on to treat the child's work as committed.

- **root cause** — the run discards `end-item`'s status and its output, so the one fact that separates a refused
  commit from an empty tree — the exit status, and the `loop: end-item: could not commit the fix` line
  (`tools/loop/worktree.sh:521`) — reaches no step, no note and no arm.
- **red case** — `run#aRefusedEndItemCommitIsNamedByTheRun` fails on the base commit `5cb1649`
  (`evidence/red-on-head.log`): the item's own step reads
  `end-item returned — HEAD 54ada13beba7 (base 54ada13beba7)` for a tree whose `pre-commit` hook exits 1 after both
  commits were attempted, and the escalation the run writes is `reported success but the tree is still at the base
  commit — nothing was committed`, which names no refusal. It passes on the change (`evidence/green-on-change.log`)
  with `end-item's commit was refused (status 2): loop: end-item: could not commit the fix — the tree stands
  uncommitted at HEAD 54ada13beba7 (base 54ada13beba7)`, and the one mutation that puts the discarded status back
  turns it red again for that reason (`evidence/revert-check.log`, `1264.1`).
- **owning requirement** — `agent-issue-loop`, "The run verifies rather than trusts" (`openspec/specs/agent-issue-loop/spec.md:597`),
  beside its scenario "A claim without a commit is blocked", amended here with "A commit the project's own hook
  refused is named, and its tree read as uncommitted".
- **route** — `guidelines/Backlog.recipes.md`, its section `7b` "What an item costs, and the bounds on it", whose
  paragraph on what a child the run ends leaves already states that *the run reads the child's status before it
  commits*: this change makes the same reading hold on the arm where the commit itself is refused.

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## What Changes

- `end-item`'s status is read (`|| end_item_status=$?`) and so is the last line it printed; a non-zero status names
  the refusal, its status and the head the tree stands at in the run's own step
  (`tools/loop/run.sh:1623` — see `design.md` for the pointer), and the item's note carries the same words because the
  arm that follows decides on `commit_refused` instead of reading the tree as committed (`tools/loop/run.sh:1865`).
- The work stays where `end-item` left it. Nothing here discards a tree because a hook is the project's (issue #173);
  the case asserts `demo-fix.txt` is still the tree's after the arm, and the run's own state names the path it kept the
  worktree at.
- The commit is **not** retried and is **not** made to succeed: the hook is the project's, and a run that worked
  around it would commit what a person configured git to refuse.

## What it does not claim

- It does not change what a child the run itself ended commits (`tools/loop/run.sh:1616`'s branch, issue #271), and it
  does not touch the two other `end-item` call sites — the change child that stopped at the diff
  (`tools/loop/run.sh:1198`) and the rework worker (`tools/loop/run.sh:2359`). Those arms are #1187's to lift into the
  `commit` phase, and this change names them in `design.md` rather than editing them.
- It does not answer whether the discarded status is the mechanism behind the 2026-12-06 instance that #1237 recorded
  as measured-unmeasured; it makes that instance readable, which is what the item asked for.
