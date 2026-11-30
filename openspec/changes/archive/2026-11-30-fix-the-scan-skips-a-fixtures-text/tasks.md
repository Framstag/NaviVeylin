# Tasks — the scan skips the text a fixture writes

## 1. The red case

- [x] 1.1 `driver#aFixturesTextIsNotACaseBody` is written in `tools/loop/tests/loop-cases.sh`, and its row and its arm
      are in `tools/loop/tests/loop-case-index.sh`. Verification: `bash tools/loop/tests/loop-selftest.sh --case
      'driver#aFixturesTextIsNotACaseBody'` fails on the base `5aa960b1` with `expected 'alpha#One beta#Two ', got
      'alpha#Nested alpha#One alpha#One beta#Two '`, recorded in `evidence/red-on-base.log` and
      `evidence/red-on-base.xml`; it passes on this tree (`PASS driver#aFixturesTextIsNotACaseBody`).

## 2. The scan

- [x] 2.1 `tools/loop/tests/split-cases.sh` carries one `awk` prelude that says whether the line it is on belongs to
      the file's own shell — a here-document it opened, or a quoted assignment that does not close on its own line —
      and both `ids_of` and the move pass call it. Verification: `bash tools/loop/tests/split-cases.sh --list` on this
      tree prints 595 ids and no id twice, the set `bash tools/loop/tests/loop-selftest.sh --list` declares (595 ids on
      this tree: the 594 the base declares plus this change's own case).
- [x] 2.2 the pass starts a block only on a line the scan calls the file's own, and ends one only on a `}` the scan
      calls the file's own. Verification: the case's `grep -c` assertions on the text the fixture wrote — one
      `case_alpha_Nested()` in the moved group's file, none left in the cases file, and the quoted assignment's own
      `case_alpha_One()` still there.

## 3. The rule, where it is read

- [x] 3.1 `guidelines/Backlog.recipes.md`, the section "The gate and its suite", carries the sentence that says which of
      a cases file's lines a scan may count, with the measurement that named the defect. Verification: `bash
      tools/look.sh 'nested suite the fixture writes' --path guidelines/Backlog.recipes.md` finds it, and
      `tools/loop/evidence-check.sh` resolves the change's `LOOP-ROUTE` against the section heading (C6, 1 of 1).

## 4. The change, closed

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-scan-skips-a-fixtures-text --root .` reports
      nothing to fix, and the change is archived with its delta. Verification: the checker's own `---- evidence-check:
      PASS` line, and the archive directory the delta merged into.
- [ ] 4.2 the gate for the paths this change touched is green. Verification: the gate's own `LOOP-GATE:` line, and
      `evidence/green-on-change.log` beside it. This change is archived before its gate runs, because the tree the
      gate measures and the tree a round reads have to be one (issue #837); the gate is therefore the item's, not this
      change's own child's, and its line is the item's report.
