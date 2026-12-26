# Design — a base-carried change is not overwritten and a change owing no item refuses its item

- LOOP-ROUTE: guidelines/Backlog.md §6

## Root cause

The prepared-change path reads three different trees as if they agreed. `copy_named_change`
(`tools/loop/worktree.sh:257`) copies the project tree's ignored change directory into the item's worktree and
overwrites whatever the worktree was cut with; when the base already committed that change at `HEAD:$rel`, the copy-in
replaces the committed directory with the working tree's copy. `loop_change_restore` (`tools/loop/lib.sh:937`) refuses
over a live copy but prints only the live path, so a reader cannot distinguish the two copies in a failed-gate
restore. And the pre-screen (`tools/loop/prescreen.sh:716`) accepts any existing change directory whose readiness gate
answers `ok`; `tools/check-openspec-hygiene.sh:142` accepts `x-issue: none` as a valid declaration and line 161 skips
it in the duplicate loop, so an item naming a change that owes no item is handed a worker.

## The single fix

- `tools/loop/worktree.sh:265` — `copy_named_change` checks `gitw cat-file -e "HEAD:$rel"` before creating `$dest` and
  refuses with `refusing to replace`, naming both `HEAD:$rel` and `$src` (the working tree's copy).
- `tools/loop/lib.sh:951` — the restore refusal names both `$target` (the live copy) and `$archived` (the archived
  directory it would move back).
- `tools/loop/prescreen.sh:729` — before the readiness gate, the pre-screen reads the named change's
  `.openspec.yaml` with the same `sed` extraction `check-openspec-hygiene.sh` uses; `x-issue: none` sets
  `change_refusal` to `LOOP-CHANGE-READY: refused change-unreadable=$changes_family/$named_change/.openspec.yaml — the
  change declares x-issue: none, so it owes no item and cannot answer #$number`, leaving the item `change-not-ready`
  with the change directory as evidence and no child started.

## Alternatives eliminated

- **Checking the project tree's `git ls-files` instead of the worktree's `HEAD`**: the copy-in's destination is the
  worktree cut from the base, and the base may move; `HEAD:$rel` in the worktree is the copy the overwrite would
  replace.
- **Refusing only in one arm**: the copy-in and the restore can each replace a live change, so both refusals name both
  paths.
- **Putting the `x-issue: none` refusal in `check-change-readiness.sh`**: that checker reads the three declared
  artifacts and nothing else by design (`openspec/specs/change-readiness/spec.md`), while `x-issue` is the hygiene
  field and the pre-screen is the one reader of the named change before a child starts.
- **Parsing the YAML differently from the hygiene check**: the pre-screen reuses the same `sed` extraction, so the
  two readers cannot disagree about what `x-issue: none` means.

## Blast radius and rollback

The three edits change only error/refusal paths of the loop engine and add two cases; a run with a clean change copy
and no `x-issue: none` declaration takes the same path as before.

Rollback is the reverse of these three hunks plus the case/test and layout-bound rows.

## Open decisions

none
