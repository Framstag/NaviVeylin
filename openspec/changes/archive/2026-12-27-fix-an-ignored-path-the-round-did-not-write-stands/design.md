# Design — a gitignored path the round did not write stands

## Root cause

One mechanism: `restore_project_difference` (`tools/loop/leftovers.sh:639-642`) asks the index whether a path is
tracked, and for every path the index does not carry it runs `git -C "$LOOP_ROOT" clean -qfd -- "$p"` and
`rm -rf -- "$LOOP_ROOT/$p"`. An ignored path is never in the index, so a path the project ignores
(`git check-ignore`) is deleted like a write of the round's own.

## The single fix

In the untracked arm, before the `clean`/`rm` pair, a path `git -C "$LOOP_ROOT" check-ignore -q -- "$p"` names as
ignored is `continue`d: it is the operator's path and is left standing. The project tree's readings are the only
source of the function's paths (`tools/loop/leftovers.sh:609-610`, #1495) and they never carry an ignored path —
`git status --porcelain -uall` does not list ignored files — so an ignored path handed to the restore was not
written by the round. A gitignored write the round did make is carried by its kept patch (`outside_write_patch_of`,
#1099) and is named by that record; it is in neither reading and so never reaches this arm. Nothing else in the
function moves: the tracked arm, the state-directory and caller-path exclusions, the `LOOP-OUTSIDE-WRITE-KEPT:`
remainder reading and the exit status keep their shape.

## Blast radius

- `restore_project_difference` is called by `tools/loop/child.sh:753` with the kept patch the round wrote and by the
  probe in `run#anIgnoredPathTheRoundDidNotWriteStands`; only the untracked arm gains a branch.
- The new branch is inert on the real call: the readings never carry an ignored path, so no path of a live round's
  restore changes arm. It is the rule the function owes a path it is handed.
- `run#childWriteOutsideTheWorktreeIsNoted` (#1099) keeps its assertions: the ignored write under
  `openspec/changes/demo/x.md` is in neither reading, so the guard does not meet it and the patch still carries it.
- `tools/loop/layout.tsv` — the `leftovers.sh` bound is raised from 929 to 935 for the six lines this adds.

## Alternatives eliminated

- **Deciding by the kept patch** (the previous attempt's `from_patch` flag) was eliminated when #1495 removed the
  patch as a path source: the function no longer reads its paths from the patch, so a flag recording that origin is
  dead, and #1495's requirement keeps the patch from deciding what is removed.
- **Filtering the readings through `git check-ignore` before the loop** was eliminated because it would drop the
  path silently: the rule is stated where the removal happens, and the `continue` leaves the path for the
  `LOOP-OUTSIDE-WRITE-KEPT:` reading to name if it is still a difference.

## Rollback

Delete the four-line guard from `restore_project_difference`'s untracked arm and restore the `leftovers.sh` bound to
929; `run#anIgnoredPathTheRoundDidNotWriteStands` goes red again.
