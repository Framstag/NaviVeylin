# Tasks: fix-a-ranged-read-of-undelivered-lines-is-served

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/repeat.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `repeat#aRangedReadOfUndeliveredLinesIsServed`: one child reads a 12-line file whole (the bound cuts delivery
      at line 6), reads it whole again, asks a ranged read `lines:7-12` of lines it was never handed, then reads the
      whole file again. Registers the name in the case list and dispatch table.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'repeat#aRangedReadOfUndeliveredLinesIsServed'` fails on
      the base (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`, 2026-12-20T07:56:10Z).
- [x] 1.2 `tools/loop/layout.tsv` — raise the `tests/cases/repeat.sh` row to 548 and the
      `tests/loop-case-index.sh` row to 834 with their reasons, so the new case and its arm fit their bounds.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` passes.

## 2. The fix

- [x] 2.1 `tools/pi-trim-result.mjs` — add `readRange`, `deliveredContentLines`, `rangesCovered` and
      `addDeliveredRange`; serve a ranged read of lines not held without counting or recording it; record the
      delivered lines, size and range after the bound cut; word the notice as delivered rather than whole.
      Verify: `repeat#aRangedReadOfUndeliveredLinesIsServed` passes and the four `repeat#` neighbour cases pass.
- [x] 2.2 `tools/loop/tests/loop-mutations.sh` — record `1478.1` (drop the undelivered-range guard) and `1478.2`
      (quote the raw result's line count in the notice).
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1478.1,1478.2` — red, restore, green
      (`evidence/mutation-1478.log`).

## 3. The prose and the delta

- [x] 3.1 `guidelines/Backlog.recipes.md` (the repeat-read section) — state that the notice's range and size are what the child was
      actually handed after the bound cut, and that a ranged read of lines the child does not hold is served.
      Verify: `tools/look.sh --section 'LOOP_REPEAT_READ' --path guidelines/Backlog.recipes.md` carries both.
- [x] 3.2 `openspec/specs/agent-issue-loop/spec.md` — rewrite the requirement body to the ≤500-character bound and add
      the scenario "A ranged read of lines the child was never handed is served" naming its case.
      Verify: `bash tools/check-openspec-hygiene.sh` reports the over-long count at or under the baseline.
