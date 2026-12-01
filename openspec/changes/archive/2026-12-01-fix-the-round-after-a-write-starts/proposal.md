# Fix: the round after a write starts, and a case that proves it

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Observed.** The start-time refusal — the arm that ends a run when the project's own tree carries a difference the
landing would merge over — sits at `tools/loop/run.sh:655-666` (`loop_emit project-dirty` at `:656`). No case reaches
it. Measured on the run's base commit:

```
$ git grep -n "project-dirty" HEAD -- tools/loop/tests/
$ echo $?
1
```

Not one case file names the event, the arm or its message: the `loop-cases.sh:6299` the item cites predates the move
of the `run#` group into `tools/loop/tests/cases/run.sh` (issue #1129), and the assertion it named is gone with it.
What holds the run's chain alive — the round that wrote the project's own tree is taken back (issue #1124, the call at
`tools/loop/child.sh:694`), so the **next item of the same run** meets the tree it was handed and starts instead of
refusing — is therefore inferred from the code alone, which is what the parent item's own reviewer recorded
(#1098, `reviewer-report-1.md:76`).

**What the item delivers.** `run#theRoundAfterAWriteStarts`, one case: two items in one run, the first item's child
writing a path in the project's own tree the way `run#childWriteOutsideTheWorktreeIsNoted` makes its stub write, the
first item closing, the second item starting and closing. The assertions are both items `done` and `closed`, no
`project-dirty` line on the transcript, and the first item's record carrying `LOOP-OUTSIDE-WRITE-RESTORED:` naming the
path the round took back.

The case is registered by its id in the suite's one declaration (`tools/loop/tests/loop-case-index.sh:279` for the
list, `:904` for the dispatch), so the row is a row of the file whose body it names.

**Surface.** `surface: 1 case added, 2 index rows, 1 mutation record — ./tools/look.sh 'project-dirty' (0 case files
name it at HEAD); ./tools/loop/tests/loop-mutations.sh --list --files tools/loop/child.sh | grep -c 1125`

**Bound it does not claim.** It adds no production code, does not change the refusal arm's wording, and says nothing
about a tree that was dirty before the run began (#988) — only about a difference this run's own child made.

**Split out of**: #1098.
