# Proposal — a round that answered nothing leaves a clean tree

## Why

**Observed.** On 2026-12-06 the epic chain refused to start anything from 11:28 until a person reset the tree, twice in
one day counting the same shape on the night of the 4th. `#1233`'s round ended at 11:28 leaving **six staged files** in
`.pi/worktrees/loop` (`openspec/specs/agent-issue-loop/spec.md`, `tools/loop/tests/cases/run-8.sh`,
`tests/fixtures/pi`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`, …), and every round
after it stopped with `the item could not be started: the worktree is not clean — the leftovers are #1233's (branch
fix/issue-1233-…)`.

**The mechanism, as the tree stands today.** The arm that ends on a child which answered nothing
(`tools/loop/run.sh:1636`) reads the tree, unpicks the item and then either spends the recorded retry or stops:

- the retry `continue` (`tools/loop/run.sh:1678`) re-enters the item loop, and the stop
  (`tools/loop/run.sh:1680`) ends the run;
- neither `keep_leftovers` (`tools/loop/leftovers.sh:207`) nor `discard_kept_worktree`
  (`tools/loop/leftovers.sh:489`) is called between them: their only callers are the arm that ends a child the run
  killed (`tools/loop/child.sh:653`) and the two start-time refusals (`tools/loop/run.sh:574`,
  `tools/loop/worktree-arm.sh:201`), so the work the silent round left stands in the working copy and the next start
  refuses it.

The evidence is the run's own record and is not re-derived here: `.pi/issue-loop/runs/2026-12-06T09:41:39Z.json`
(`worker fail` exit 124 at 09:55:48, `worker-checkpoint` ok at 10:22:09 applying
`items/1233/leftover-from-killed-run.patch` onto `479ab0f8ba23`, `worker-answer-retry` ok at 10:22:30, `worker-answer`
fail at 10:22:31, run stop at 10:27:48) and `.pi/issue-loop/epic-runs.log:12138` (`end-item returned — HEAD
479ab0f8ba23 (base …)` with the six paths still present).

**The owner's decision** (recorded on the item, 2026-12-06T13:23:03Z) is option **A**: the round that ended tidies up
after itself — a round that produced no answer writes its work to the item's saved copy and then clears the loop's
working copy, so no later start is refused by the run's own dirt. The two mechanisms the item first named are refuted
and are not re-tested; the refusal for a *foreign* tree (work no patch records, #271/#664) is untouched.

**Measured, on the base this change starts from** (`red-on-head.log`): the case
`run#aRoundThatAnsweredNothingTwiceLeavesACleanTree`, run against HEAD with this change reverted, fails at
`the round's work was discarded without a record` — no patch is written at all — and with only the discard dropped
(`tools/loop/tests/loop-mutations.sh` 1237.1) it fails at `the retried start meets no work of this round's own:
expected '', got 'A  demo-fix.txt'`.

## What the item delivers

- **The arm tidies up after itself.** `tools/loop/run.sh:1648` — before the retry and before the stop — writes the
  round's own dirt to `<item dir>/leftover-from-killed-run.patch` (`own_leftovers_of "$issue" || keep_leftovers
  "$issue"`, the guard shape `tools/loop/worktree-arm.sh:201` already uses, so a record this run already wrote is not
  written again) and then calls `discard_kept_worktree answer-empty-discard` with the paths it read. A discard that
  cannot make the tree clean names itself (`reset-cannot-discard`) and stops the arm there rather than retrying into
  the paths it printed.
- **The case** `run#aRoundThatAnsweredNothingTwiceLeavesACleanTree` in `tools/loop/tests/cases/run-8.sh`: a run of one
  item whose worker answers nothing twice over work its own refused `pre-commit` hook could not commit, asserting the
  patch is written, the record is written once, the kept worktree's own status is empty, no start is refused for the
  run's own dirt, and the case leaves no dirt of its own.
- **The falsification** `tools/loop/tests/loop-mutations.sh` 1237.1, and the owning rule in
  `guidelines/Backlog.recipes.md` §7d beside the child-silence paragraph it belongs to.
