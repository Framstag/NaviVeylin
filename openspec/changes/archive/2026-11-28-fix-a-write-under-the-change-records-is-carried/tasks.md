# Tasks

## 1. The walk

- [x] 1.1 `tools/loop/leftovers.sh` — `outside_write_patch_of` walks the directory the profile names as the
      project's change records, the walk `keep_leftovers` already takes (`:215-232`): each path
      `git -C "$LOOP_ROOT" ls-files --others --ignored --exclude-standard -- "$record_dir"` copies into the patch as
      a `/dev/null → b/<path>` hunk under the same 262 144-byte bound, each larger path named in a `# … not copied`
      line, and every other ignored path named in the patch's header at the header's bound of forty. `record_dir` is
      taken locally from `LOOP_UNTRACKED_RECORD_DIR`, trailing slash removed, as `keep_leftovers` takes it from
      `run.sh`'s global. Nothing is written when the phase left nothing, and no header is written into an empty
      patch.
      Verify: `tools/look.sh '^outside_write_patch_of' --path tools/loop/leftovers.sh` shows the function, and
      `driver#noEngineFileExceedsItsBound` → `PASS` (505 lines under the row's 528).
- [x] 1.2 `tools/loop/child.sh` — the call `outside_write_patch_of "$phase"` moves above `if project_state_differs`,
      because that condition's reading cannot name an ignored path; the line, the note and the transcript's sentence
      below it are unchanged and still speak only of a difference the comparison saw.
      Verify: `tools/look.sh 'outside_write_patch_of "\$phase"' --path tools/loop/child.sh` shows the call above the
      condition, and `driver#everyPrintOnlySiteIsConverted` → `PASS` (every new print site is a redirect).

## 2. The case and its false twin

- [x] 2.1 `tools/loop/tests/loop-cases.sh` — `run#childWriteOutsideTheWorktreeIsNoted` gains a write under the
      fixture's ignored `openspec/changes/demo/x.md` and two arms: the kept patch carries
      `+++ b/openspec/changes/demo/x.md`, and the item's note names no such path — a write carried is not a write
      recorded. The fixture's own `.gitignore` gains the project's two lines, so the path is ignored there as it is
      here.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case run#childWriteOutsideTheWorktreeIsNoted` →
      `PASS run#childWriteOutsideTheWorktreeIsNoted` (`evidence/green-on-change.log`).
- [x] 2.2 A versioned mutation for the invariant, `1099.1` (`tools/loop/tests/loop-mutations.sh`): the record
      directory emptied while the case stays. The mutation lands, the case fails on its own arm and not on a
      neighbour's — `the patch carries a write under the ignored change records, which no status reading could name`
      — the file is restored, and the case is green again.
      Done: `evidence/revert-check.log`; `red-when-mutated: 1 · not-noticed: 0 · restore-failures: 0`.
      Verify: `bash tools/loop/tests/loop-mutations.sh --check --files tools/loop/leftovers.sh` → `every selected
      record applies to the file it names`.

## 3. Evidence and archive

- [x] 3.1 The logs this change cites are copied into `evidence/` at the moment they are produced, and
      `bash tools/loop/evidence-check.sh openspec/changes/fix-a-write-under-the-change-records-is-carried --root .`
      reports no refusal.
- [x] 3.2 Archive the change with the delta it merges (`openspec archive --yes`), so the tree the gate measures is
      the tree a round reads (issue #837).
