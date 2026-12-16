# An empty directory under openspec/changes is read as an open change

## Why

`tools/check-openspec-hygiene.sh` treats every directory under `openspec/changes/` except `archive/` as an open
change (`tools/check-openspec-hygiene.sh:127`). A directory whose files are gone — untracked, so git neither
notices nor restores them — carries no `.openspec.yaml`, so the fifth class reads no `x-issue:` and no `created:`
and refuses it (`tools/check-openspec-hygiene.sh:145-155`). The step exits 1 on a tree whose changes are all
healthy. `gate.sh`'s branch for a red that names no case then subtracts that step whole (`tools/loop/gate.sh:989`),
so every item's gate inherits the refusal as an unnamed base red.

**Root cause.** The open-change scan keys on the directory's existence, not on its holding a file, so a husk is
indistinguishable from a change written before the field was required and the only answer the scan has is a
refusal.

**Measured on the base of this change** (2026-12-16): the red case
`artifact-hygiene#anEmptyChangeDirectoryIsSkipped` builds the selftest's clean tree plus an empty directory
`openspec/changes/left-behind` and runs the checker; it exits 1 with the finding "no 'x-issue:' field and no
'fix-issue-<N>-' name". The case's XML and the checker's output are in the change's `evidence/`.

**Surface.** 1 case added, 0 rewritten, 0 fixtures realigned —
`./tools/look.sh 'openspec/changes/\*/|change_dir|open change' --path tools` names
`tools/check-openspec-hygiene.sh` (the scan) and `tools/tests/check-openspec-hygiene-selftest.sh` (its red half);
the loop's own fixtures simulate a red step, not an empty change directory.

## What Changes

- The open-change scan skips a directory that holds no file at all, and prints one line naming it, because a
  directory that once held a change and now holds nothing is worth a reader's attention even when it is not a
  refusal.
- The selftest gains the case that proves it: an empty directory beside a healthy change exits 0 and is named in
  the pass's output.

## Impact

- Affected capability: `documentation-ownership` (the requirement "An open change names the issue it is for"
  gains one scenario).
- Affected files: `tools/check-openspec-hygiene.sh`, `tools/tests/check-openspec-hygiene-selftest.sh`, and the
  archived delta.
- No compiled file changes; the structural check is the checker and its selftest.

LOOP-ROUTE: guidelines/BuildGate.md §2a
