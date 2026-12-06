# Tasks

## 1. The pass

- [x] 1.1 Add class 7 to `tools/check-openspec-hygiene.sh`: every `### Requirement:` body of every `spec.md`
  under `openspec/specs/` (found, so nested capabilities are included), its non-blank lines joined by one space,
  counted over 500 characters; a `::error::` naming each over-bound requirement as `path:index (N characters)`
  when the count is above the baseline; the count and the baseline printed on every run.
  Verify: `bash tools/check-openspec-hygiene.sh --root .` prints `Shipped spec requirements over the
  500-character bound: N (baseline B).`
- [x] 1.2 Record the measured count in `architecture/openspec-requirement-bound.baseline`.
  Verify: the number printed by 1.1 equals the file's line, and the same run exits 0.
- [x] 1.3 Extend the script's own header (class list, "six" → "seven") and its green-run sentence.
  Verify: the header's numbered list has a 7th entry and the final line names the requirement bound.

## 2. The red half

- [x] 2.1 Add `artifact-hygiene#theShippedSpecRequirementBoundIsRead` to
  `tools/tests/check-openspec-hygiene-selftest.sh`, with `bound_body`/`bound_spec` helpers that write a spec whose
  requirement body is exactly N characters: 501 is refused with its file and index `0`, 500 passes, and a recorded
  baseline of one accepts the 501-character body — the count beside the baseline printed in all three runs.
  Verify: `bash tools/tests/check-openspec-hygiene-selftest.sh --case artifact-hygiene#theShippedSpecRequirementBoundIsRead`
  exits 0.
- [x] 2.2 Revert-check the case: delete the class 7 block from the script, run 2.1's case and confirm it fails
  for the pass's absence, restore the block and confirm it passes.
  Verify: the two runs are recorded in the change's `evidence/` with the case's own output.

## 3. The sentences the rule owes

- [x] 3.1 `AGENTS.md`: name the hygiene pass beside the sentence that states the bound, so the sentence's second
  half has a reader a person can find.
  Verify: the sentence naming the pass sits within the bullet that states the bound.
- [x] 3.2 `guidelines/Structure.md` §4: name the second instance of the ratchet shape and its baseline file.
  Verify: `tools/look.sh 'the ratchet shape' --path guidelines/Structure.md` names §4's sentence.

## 4. The delta

- [x] 4.1 No compiled file is touched, so the gate's build task is replaced by the structural check of the
  artifacts this change edits:
  `openspec validate fix-the-shipped-spec-s-requirement-bound-is --strict`.
  Verify: the command exits 0.
