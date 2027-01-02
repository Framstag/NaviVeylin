# Tasks

## 1. The pass

- [x] 1.1 Add class 8 to `tools/check-openspec-hygiene.sh`: read every tracked file (plus the untracked ones git
  would carry; the plain tree outside a repository) for a line beginning `<<<<<<< `, a line of exactly seven `=`, or
  a line beginning `>>>>>>> `, and refuse each with its `path:line`.
  Verify: `bash tools/check-openspec-hygiene.sh` exits 0 on the repaired tree and prints the new clause in its green
  sentence.
- [x] 1.2 Extend the script's header: "seven" → "eight" and the class-8 entry.
  Verify: the header's numbered list ends at 8 and the green sentence names the conflict marker.

## 2. The red half

- [x] 2.1 Add `artifact-hygiene#aConflictMarkerIsRefused` to `tools/tests/check-openspec-hygiene-selftest.sh`: a
  clean fixture plus one file carrying the three shapes on lines 1-3, refused with each line named.
  Verify: `bash tools/tests/check-openspec-hygiene-selftest.sh --case artifact-hygiene#aConflictMarkerIsRefused`
  exits 0, and the whole file exits 0 with 15 cases.
- [x] 2.2 Revert-check the case: comment out class 8's refusal, run the case and confirm it fails for the pass's
  absence, restore and confirm it passes.
  Verify: the two runs are `evidence/revert-check-red.log` and `evidence/revert-check-green.log`.

## 3. The sentence the rule owes

- [x] 3.1 `openspec/specs/documentation-ownership/spec.md` delta: add the requirement "A scanned file carries no
  conflict marker" with the scenario naming the case.
  Verify: `openspec validate fix-a-conflict-marker-is-refused --strict` exits 0.
