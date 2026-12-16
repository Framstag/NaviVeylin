# Tasks

## 1. The scan

- [x] 1.1 In `tools/check-openspec-hygiene.sh`, before the open-change scan reads a directory's
  `.openspec.yaml`, skip a directory that holds no file at all (`find "$change_dir" -type f -print -quit`) and
  print one line naming it; leave every directory that holds a file unchanged.
  Verify: `bash tools/check-openspec-hygiene.sh --root .` on a throwaway tree whose only blemish is an empty
  `openspec/changes/left-behind` prints `Skipped openspec/changes/left-behind` and exits 0.

## 2. The red half

- [x] 2.1 Add `artifact-hygiene#anEmptyChangeDirectoryIsSkipped` to
  `tools/tests/check-openspec-hygiene-selftest.sh`: the clean tree plus an empty `openspec/changes/left-behind`,
  asserting exit 0 and one line naming the skipped directory.
  Verify: `bash tools/tests/check-openspec-hygiene-selftest.sh --case artifact-hygiene#anEmptyChangeDirectoryIsSkipped`
  exits 0.
- [x] 2.2 Revert-check the case: restore the pre-change scan (remove 1.1's skip), run 2.1's case and confirm it
  fails with the `x-issue:` refusal, then restore the skip and confirm it passes.
  Verify: both runs and their output are recorded in the change's `evidence/`.
- [x] 2.3 Run the whole selftest and `openspec validate --changes --strict`; copy the case's XML into the
  change's `evidence/` and the item's directory.
  Verify: `bash tools/tests/check-openspec-hygiene-selftest.sh` reports all cases passed; the XML files exist
  where the report names them.

## 3. The verification the guideline names

- [x] 3.1 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-an-empty-change-directory-is-no-change --root .`
  from the change root and fix what it reports.
  Verify: it prints only notes, no `FAIL`.
- [x] 3.2 Classify this change's delta in `tools/feature-list/specs.json` if it introduces an unnamed requirement
  id; the requirement is modified, so state that no new id is owed.
  Verify: `tools/feature-list` reports no unnamed id for `documentation-ownership`.
