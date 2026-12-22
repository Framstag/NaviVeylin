# Design — the restore spares a pre-existing ignored change record

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Root cause

`restore_project_difference` (`tools/loop/leftovers.sh:560`) read its candidate paths from the kept outside-write
patch when the patch existed. That patch's ignored walk (`outside_write_patch_of`) copies every gitignored file under
`LOOP_UNTRACKED_RECORD_DIR` (`openspec/changes`) into the patch, including files the operator already had before the
child ran. The project-state reading (`project_state`) is `git status --porcelain`, which omits ignored paths, so the
existing "a path the caller had already changed" exclusion never matched them and the untracked branch removed each
pre-existing record (`git clean -fd`, then `rm -rf`). That is the 34 change directories emptied on 2026-12-18.

## The single fix

`project_records_state` (`tools/loop/evidence.sh:294`) returns the sorted ignored paths under
`LOOP_UNTRACKED_RECORD_DIR`. `run_child` snapshots it before the child starts (`tools/loop/child.sh:285`) and hands
it to the restore beside the kept patch (`tools/loop/child.sh:723`). `restore_project_difference`
(`tools/loop/leftovers.sh:560`) keeps the patch's paths as its candidate set, adds any record path that appeared
since the snapshot, and skips a candidate the before snapshot already held (`tools/loop/leftovers.sh:595`). A
pre-existing ignored change record is left where it stands; a record the round wrote is still taken back even though
the status reading cannot see it. The status reading's before-entry exclusion is untouched, so a path the caller had
already changed is still named `LOOP-OUTSIDE-WRITE-NOT-OURS:`.

## Blast radius

Three engine scripts (`evidence.sh`, `child.sh`, `leftovers.sh`), their `layout.tsv` bounds and the new
`project_records_state` row in `shared.tsv`, two mutation records realigned to the new call line, the new case and
its index row, one guideline paragraph in `guidelines/Backlog.recipes.md` section 7a (`:326`), and the delta to the
restore requirement in `openspec/specs/agent-issue-loop/spec.md` (`:7477`). `layout.tsv` also realigns
`tests/cases/run-7.sh`'s bound from 1 134 to 1 139 because base commit ad3430f06 grew that file past its bound, which
would otherwise keep `driver#noEngineFileExceedsItsBound` red for every engine-file change.

## Rollback

Revert the diff: the `project_records_state` helper and the before snapshot go, `restore_project_difference` returns
to reading only its patch or status paths, the new case returns red, and the pre-existing ignored records are
deleted again. Nothing persistent is migrated.

## Alternatives the evidence eliminated

- **Skip every ignored path (`git check-ignore -q`).** That guard was tried as `e685d3c7d` and reverted as
  `f400be667`: it broke `run#childWriteOutsideTheWorktreeIsNoted`, because a child's gitignored write into
  `openspec/changes/demo/x.md` is exactly the outside write the patch carries and the restore must take back (#1099,
  #1479).
- **Add ignored paths to `project_state`.** The comparison's recorded note would then name the ignored write, while
  `run#childWriteOutsideTheWorktreeIsNoted` asserts that the comparison records nothing for it (`assert_not_contains
  "$readings" "openspec/changes/demo"`). The record-dir reading therefore stays separate from the recorded
  difference.
- **Drop the patch's paths from the restore.** A path the caller had already changed and left unchanged through the
  round does not appear in the before/after status difference, so the reviewer round could not name it under
  `LOOP-OUTSIDE-WRITE-NOT-OURS:` and `run#childWriteOutsideTheWorktreeIsNoted` failed. The patch remains the
  candidate set, with the before record reading deciding which of its ignored paths are pre-existing.

## Open decisions

none
