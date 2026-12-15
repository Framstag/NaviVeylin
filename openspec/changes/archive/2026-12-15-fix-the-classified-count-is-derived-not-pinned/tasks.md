# Tasks — #1340, the classified count is derived, not pinned

## 1. The red case, on the base, before the case is repaired

- [x] 1.1 Add `theClassifiedFileCountIsNotPinnedToTheTree` to
      `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt`: it reads the case's own
      source through `ProjectRoot.resolve(...).readText()` and refuses a numeric literal compared against
      `report.files` and a `files=<digits>` literal in the expected summary. Verification: on the base, with
      `greenRunPrintsFigures` still pinning `921`, the case fails —
      `./gradlew :architecture:test --tests "com.naviveylin.architecture.StructureReportTest" -PforceTests
      --no-build-cache`, tally copied to `evidence/red-StructureReportTest.xml` and to the item's evidence
      directory; `greenRunPrintsFigures` itself is green in the same run, which is the point — the tree's count is
      `921` today and moves tomorrow.

## 2. The figure is derived

- [x] 2.1 `greenRunPrintsFigures` compares `report.files` against `ProjectSources.sourceFiles().size` and builds the
      expected summary line from the report's own `rows`, `files`, `exemptions`, `rules` and `extent`.
      Verification: 1.1's case is green in a rerun of the same command, tally `evidence/green-StructureReportTest.xml`
      (`tests=3 failures=0`), and no literal of the tree's size remains in the file —
      `./tools/look.sh 'files=\d' --path architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt`
      names nothing.

## 3. The guideline states the constraint the guard enforces

- [x] 3.1 `guidelines/BuildTests.md` §6 gains the rule bullet: a case derives a figure that moves with the tree from
      the source set that produces it, and the case that refuses a literal is the guard. Verification:
      `bash tools/check-doc-routes.sh` still resolves every section reference, and
      `./tools/look.sh --section '^## 6\. Test constraints' --path guidelines/BuildTests.md` prints the bullet.

## 4. Evidence, classification and the gate

- [x] 4.1 Both XMLs copied into the change's `evidence/` and the item's evidence directory;
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-classified-count-is-derived-not-pinned --root .`
      reports PASS, and the change's capability is already classified in `tools/feature-list/specs.json`
      (`architecture-test-suite`, area `build-tooling`), so no row is added.
- [ ] 4.2 The archive and `./tools/loop/gate.sh` run once from the change root; the `LOOP-GATE:` tally is copied
      from the gate's own log.
