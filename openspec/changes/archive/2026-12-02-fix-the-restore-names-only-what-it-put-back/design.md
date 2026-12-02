# Design — the restore names only what it put back

## Root cause

One mechanism: `restore_project_difference` (`tools/loop/leftovers.sh:517`) performs the restore and then names every
path of the difference as restored, without ever reading whether its own restore succeeded. The two arms do it in the
same way — the tracked one drops the exit status of `git checkout --` (`:548`), the untracked one runs
`git clean -qfd` and a conditional `rm -rf` (`:550-551`) and does not ask the tree afterwards — and the single append
at `:553` is the line the `LOOP-OUTSIDE-WRITE-RESTORED:` printer reads (`:567`). So a checkout that cannot write
(a path whose directory the round made read-only) leaves the path standing and is printed as put back, while the
`LOOP-OUTSIDE-WRITE-KEPT:` reading three lines below names the same path as still standing.

## The single fix

The append becomes conditional on the arm's own result:

- tracked: `restored="$restored$p "` only inside `if git -C "$LOOP_ROOT" checkout -- "$p" >/dev/null 2>&1; then`;
- untracked: the same append only when `[ ! -e "$LOOP_ROOT/$p" ]` after `clean` and `rm`.

`restored` keeps its order, its space-trailing shape and its `printf` at `:567`; nothing else in the function moves.
The mutation record `1142.1` drops the status check in the tracked arm, which is the shape the defect had.

## Blast radius

- The line's text is read in exactly one other place: `landing_write_paths` (`tools/loop/leftovers.sh:105-114`) greps
  `LOOP-OUTSIDE-WRITE-RESTORED:` out of an item's transcripts to hand the landing the paths a round took back. The
  narrowing is correct there rather than harmful: the landing exists for paths that are *gone* from the live tree, and
  a path the restore could not take back still stands in it, where `landing_reads_the_difference` reads it from the live
  dirt. `run#mergesOverADifferenceItCannotPlace` is the case that reads that arm and stays green.
- The `KEPT` arm and the function's `return 1` are #1098's and are not touched; the case asserts them unchanged.
- The guideline's take-the-difference-back paragraph (`guidelines/Backlog.recipes.md`, under "Running one item: the
  script, the child and the package") gains one sentence, so the rule text and the printer
  agree after the change.
- `tools/loop/layout.tsv`'s `leftovers.sh` row: the file grows by the comment and the two conditionals, so its bound is
  raised in the same diff, per `driver#noEngineFileExceedsItsBound`.

## Alternatives the evidence eliminated

- **A fourth arm, `LOOP-OUTSIDE-WRITE-UNRESTORED:`.** Eliminated: the `KEPT` reading already names exactly that
  remainder, from the tree rather than from a second list, and one fact with two names is the defect this change is
  about. The item also bounds itself to leaving the `KEPT` and patch arms alone.
- **Asking the tree per path after the whole loop** (one `project_state` and a membership test per path). Eliminated:
  `now=$(project_state)` already runs at `:560` for the `KEPT` arm, and a per-path variant would read the tree once per
  path or duplicate the reading the function already takes.
- **Renaming the arm's field rather than gating it** (printing `attempted=` beside `restored=`). Eliminated: a
  consumer would have to learn a second vocabulary for a boolean, and the shipped requirement already states the arm's
  meaning as "the paths its checkout put back".

## Rollback

Two `if`s and one assertion revert in one commit; no state, no migration, no configuration key. The bound row and the
guideline sentence revert with them.

## Red and green

Red: the case with this change's assertion, production at HEAD — `FAIL
run#childWriteOutsideTheWorktreeIsNoted`, `loop-selftest: 1 of 1 cases failed` (tests=1 failures=1, not retained — the
fixture transcript's own report line, which has no JUnit XML), 2026-12-02
(`evidence/red-on-base.log`). Green: the same case after the fix (`evidence/green-on-change.log`), and the mutation
record reddening it again (`evidence/mutation-1142.1.log`).
