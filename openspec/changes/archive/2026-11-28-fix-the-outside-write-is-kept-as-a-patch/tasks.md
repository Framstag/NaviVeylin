# Tasks

## 1. The writer

- [x] 1.1 `tools/loop/leftovers.sh`: add `outside_write_patch_of <phase>` beside `keep_leftovers` — `git -C "$LOOP_ROOT"
      diff HEAD --no-color` for the tracked half, each `git ls-files --others --exclude-standard` path as a `diff -u
      --label /dev/null --label b/<path>` hunk, a path above 262 144 bytes named in a `# … not copied` comment as
      `keep_leftovers` names it, the file at `<item_dir>/outside-write/<phase>.patch`, nothing written when the phase
      is not a plain name or the item's directory cannot be written. It sets the global `outside_write_patch` and
      prints nothing: `driver#everyPrintOnlySiteIsConverted` admits no print site that is not a redirect, a pipe or a
      value hand, and `keep_leftovers` already takes this shape for `$leftover_patch`.
      Verify: `tools/look.sh '^outside_write_patch_of' --path tools/loop/leftovers.sh` finds the function, and
      `driver#everyPrintOnlySiteIsConverted` → `PASS`.
- [x] 1.2 `tools/loop/child.sh`: call it where the difference is recorded — `outside_write_patch_of "$phase"` before
      `outside_write_line`, and append `; the difference is kept in $outside_write_patch` to `outside_write_note` —
      so the transcript line, the item's note and the file name one another. The phase is the report file's own name
      (`$phase`, the round's report), not the prompt's, because every round of a role is handed a prompt of the same
      name.
      Verify: `tools/look.sh 'outside_write_patch_of "\$phase"' --path tools/loop/child.sh` shows the call, not the
      empty string the ended process left in its place.
- [x] 1.3 `tools/loop/evidence.sh`: `outside_write_line` keeps its signature and sentence and gains one clause — when
      `outside_write_patch` is non-empty it appends `; the difference is kept in <path>`. A round whose difference
      left nothing to keep sets the global empty and the line reads exactly as it did.
      Verify: `run#childWriteOutsideTheWorktreeIsNoted` still asserts the line's first clause.
- [x] 1.4 `tools/loop/layout.tsv` keeps `leftovers.sh`'s row owning the new function, and `tools/loop/shared.tsv`
      declares the two names the engine now shares: `outside_write_patch_of` (`leftovers.sh`, read by `child.sh`) and
      `outside_write_patch` (`leftovers.sh`, read by `child.sh` and `evidence.sh`).
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#anOwnedFunctionIsInItsOwnersFile'` →
      `PASS`, `--case 'driver#theSharedNamesAreDeclared'` → `PASS`, and the row's bound (528) still stands over the
      file's 466 lines (`driver#noEngineFileExceedsItsBound`).

## 2. The case

- [x] 2.1 `tools/loop/tests/loop-cases.sh`: `run#childWriteOutsideTheWorktreeIsNoted` gains six arms — the patch exists
      at `<item>/outside-write/worker-prompt.patch`, it carries `+++ b/demo-owned.txt`, `git apply --check` accepts it
      against the tree the run started on, the item's report names the file, the run's own note names it, and the round
      that took its write back leaves no second patch.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case run#childWriteOutsideTheWorktreeIsNoted` →
      `PASS run#childWriteOutsideTheWorktreeIsNoted` (`evidence/green-on-change.log`).
- [x] 2.2 Revert-check, one mutation: the call replaced by `outside_write_patch=""` while the case stays — the case
      fails on its first arm, `the difference a round leaves in the caller's own tree is kept as a patch of it`, and the
      file is restored byte for byte (`sha1sum -c`, `tools/loop/child.sh: OK`).
      Done: `evidence/red-when-the-writer-is-not-called.log`; green again on the restored tree, exit 0.

## 3. Evidence and archive

- [x] 3.1 The logs this change cites are copied into `evidence/` at the moment they are produced, and
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-outside-write-is-kept-as-a-patch --root .` reports
      no refusal.
- [x] 3.2 Archive the change with the delta it merges (`openspec archive --yes`), so the tree the gate measures is
      the tree a round reads (issue #837).
