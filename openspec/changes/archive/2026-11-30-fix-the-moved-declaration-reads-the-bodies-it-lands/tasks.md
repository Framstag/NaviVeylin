# Tasks — the declared rows are read from the file that received the bodies

## 1. The red case

- [x] 1.1 `driver#theCasesMoveWithoutARead` (`tools/loop/tests/loop-cases.sh:14033`) gains the declaration arm: a
      fixture whose body `delta#One` closes on `  :; }`, one group `delta` moved, the move refused, the four files
      restored; and the arm that compares `cut -f1` of the tool's `--list` against the suite's `--list` on this tree.
      Verification: the case fails on the base `f5ab5137` — `FAIL driver#theCasesMoveWithoutARead`, `the move was
      accepted over a file declaring one row for three bodies` — recorded in `evidence/red-on-base.log` and
      `evidence/red-on-base.xml` (tests=1 failures=1, 2026-11-30T15:45:29Z); it passes on this tree
      (`evidence/green-on-change.log`, `evidence/green-on-change.xml`).

## 2. The tool

- [x] 2.1 `tools/loop/tests/split-cases.sh` generates each group file's `loop_shell_cases` from the bodies that file
      holds, in file order, and the pass keeps no row log (`:232-258`). Verification: the case's arms — the written
      file's declared rows are its bodies in both fixtures — and, on this tree,
      `bash tools/loop/tests/split-cases.sh --dry-run --all-but run report nothing-to-do` printed its plan
      (`would move …`, `would write …`, `would append them to LOOP_CASE_FILES`) and wrote nothing.
- [x] 2.2 the moved rows leave `LOOP_SHELL_CASES` from the same reading of the landed files (`:260-268`).
      Verification: the case's `grep -q '<group>#'` refusal on the index, and, on this tree,
      `bash tools/loop/tests/split-cases.sh --list | cut -f1 | sort -u` and
      `bash tools/loop/tests/loop-selftest.sh --list | sort -u` print the same digest (`7197ea19…`) — 595 rows, 595
      distinct ids.
- [x] 2.3 a new reader `declared_of` (`:289-297`) reads a cases file's own declaration back, and the assertion
      (`:326-341`) refuses a file whose declared rows are not its bodies, restoring the files it wrote and naming the
      file, its rows and its ids. Verification: the case fails on the base and passes here, and the refusal it reads
      names the file and both sets.

## 3. The rule, where it is read

- [x] 3.1 `guidelines/Backlog.recipes.md`, the section "The gate and its suite", carries the sentence that says the
      declaration of a moved group is read from the file that received the bodies, with the shape that made it
      necessary. Verification: `bash tools/look.sh 'the file that received the bodies' --path
      guidelines/Backlog.recipes.md` finds it, and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-the-moved-declaration-reads-the-bodies-it-lands --root .` reports no failure.
- [x] 3.2 `tools/feature-list/specs.json` carries this change's own new requirement id, if the delta introduces one
      under the classification file's rules. Verification: this delta modifies an existing requirement and introduces
      no id — `LOOP-MEASURE-CHANGE fix-the-moved-declaration-reads-the-bodies-it-lands scenarios=2 cases=2 unnamed=0`.

## 4. The change, closed

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-moved-declaration-reads-the-bodies-it-lands
      --root .` reports nothing to fix, and the change is archived with its delta. Verification: the checker's own
      `evidence-check: PASS` line, and the archive directory the delta merged into.
- [ ] 4.2 the gate for the paths this change touched is green. Verification: the gate's own `LOOP-GATE:` line. This
      change is archived before its gate runs, because the tree the gate measures and the tree a round reads have to be
      one (issue #837); the gate is therefore the item's, and its line is the item's report.
