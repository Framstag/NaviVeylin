# Tasks — a ranged read of undelivered lines is served

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7a for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/repeat.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `repeat#aRangedReadOfUndeliveredLinesIsServed`: a whole read cut by the bound to lines 1-6, the same whole read
      refused with the delivered range and size, a ranged read of lines 7-12 served, and a whole read after it still
      refused.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'repeat#aRangedReadOfUndeliveredLinesIsServed'` fails on
      the base with `'LINE07-abcdefgh' not found in: [LOOP-REPEAT-READ: … lines:1-12 (192 characters) …]` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`tests="1" failures="1"`, `2026-12-18T23:23:47Z`).

## 2. The engine fix and its proof

- [x] 2.1 `tools/pi-trim-result.mjs` — `readRange` parses `mode="lines:N-M"`; `trimContent` records the delivered
      lines and size after the bound cut; `repeatReadResult` serves a ranged read of a range the child does not hold,
      records its delivered range, and its notice names the delivered range and size.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'repeat#*'` passes all 11 cases —
      `evidence/after-change.log`, `evidence/after-change.xml` (`tests="1" failures="0"`, `2026-12-18T23:30:58Z`).
- [x] 2.2 `tools/loop/tests/loop-mutations.sh` — records `1478.1` (guard serving undelivered range) and `1478.2`
      (delivered line count in the notice) mutate the new behaviour.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only '1478.1 1478.2'` — both red, both restored green,
      `red-when-mutated: 2` — `evidence/mutation-1478.log`.

## 3. The rule text and the delta

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7a — the repeat notice names the delivered range and size and a
      ranged read of lines the child does not hold is served; route `guidelines/Backlog.recipes.md` section 7a.
      Verify: `tools/check-doc-routes.sh` passes.
- [x] 3.2 `openspec/specs/agent-issue-loop/spec.md` — the modified requirement and its new scenario, naming
      `repeat#aRangedReadOfUndeliveredLinesIsServed`. The capability `agent-issue-loop` is already classified in
      `tools/feature-list/specs.json`, so no new classification row is introduced.
      Verify: `tools/gen-feature-list.sh --check-classification` reports the existing pending/stale set and no new
      unclassified id.

## 4. Evidence and completion before the gate

- [x] 4.1 `tools/loop/evidence-check.sh`, `./tools/loop/measure.sh` and the repeat-read census — quote the same
      census before (4 629 refusals, 3 002 ranged) and after (`evidence/repeat-read-census.log`) and keep the
      measure block (`evidence/measure.log`).
      Verify: `bash tools/loop/evidence-check.sh <change> --root .` reports no FAIL, and the change is archived
      before the gate.
