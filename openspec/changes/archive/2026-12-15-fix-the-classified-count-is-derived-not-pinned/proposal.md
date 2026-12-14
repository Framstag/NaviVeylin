# Fix: the classified count is derived, not pinned

- LOOP-ROUTE: guidelines/BuildTests.md §6

## Why

**Observed.** CI run 48990106472 reddened `:architecture:test` with 48 tests, 1 failed — `expected:<923> but
was:<921>` from `StructureReportTest#greenRunPrintsFigures` — while the structure check itself passed on the same
tree.

**The mechanism, in one sentence.** The case compares `report.files` with a literal of the tree's size
(`architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt:27-31` reads `921`, and the case
was written against `923`) and repeats that literal inside the expected summary string
(`StructureReportTest.kt:43-46`, `"rows=57 files=921 exemptions=19 rules=12 extent=44"`), so a commit that adds or
removes one source file reddens a suite whose check passed, and a real refusal then reads exactly like a stale
figure.

**Why only this figure.** `rows=57`, `exemptions=19` and `rules=12` are read from the declaration, the baseline and
`StructureRules.ALL` — the same objects the report is built from — so they move only when the object they describe
moves. `files` is the one figure that is a literal of the tree's size, and the tree's size is what every ordinary
change moves.

**The red test.** `StructureReportTest#theClassifiedFileCountIsNotPinnedToTheTree` — the case that reads the case
which names the figure and refuses a numeric literal compared against `report.files` or written into `files=<n>`.
It fails on the base, where `greenRunPrintsFigures` still pins `921`, and passes once the figure is derived from the
source set the report reads.

**Measured.** `./gradlew :architecture:test --tests "com.naviveylin.architecture.StructureReportTest" -PforceTests
--no-build-cache` — with the literal in place the guard is red, `tests="3" skipped="0" failures="1"
(2026-12-14T23:20:24Z)`, `evidence/red-StructureReportTest.xml`, and `greenRunPrintsFigures` is green in the same run
because the tree's count is `921` today; with the derived figure in place the same class is green,
`tests="3" skipped="0" failures="0" (2026-12-14T23:20:48Z)`, `evidence/green-StructureReportTest.xml`. Each guard
clause is falsified on its own: the literal count restored reddens the first (`red-StructureReportTest.xml`), the
literal summary restored reddens the second (`red-theSummary-StructureReportTest.xml`, same 3/1 tally) with the
message `the expected summary must state the report's own figures, never a literal file count`.

**The fix.** `greenRunPrintsFigures` derives the classified count from `ProjectSources.sourceFiles()` — the source
set the report classifies — and states the five figures from the report's own fields, so no tree size is written in
the case; the new guard case keeps it that way.

**Surface.** `tools/look.sh 'files=921'` names 1 file, the case itself; `tools/look.sh 'report\.files'` names 2, the
case and one archived change's task text (a historical record, not realigned). The rewritten part of the spec is one
requirement (`architecture-test-suite`, "A green run reports what it verified"); one scenario is amended, one is
added, one case is rewritten and one is added, with no fixture realigned.

## What Changes

- `StructureReportTest#greenRunPrintsFigures` compares the classified file count against
  `ProjectSources.sourceFiles().size` — the source set the check classifies — and builds the expected summary line
  from the report's own `rows`, `files`, `exemptions`, `rules` and `extent`, so no tree size is written in the case.
- `StructureReportTest#theClassifiedFileCountIsNotPinnedToTheTree` reads the case's code and refuses a numeric literal
  compared against `report.files` and a `files=<n>` literal in the expected summary; a comment that records a
  measured figure is the run's record and is not read.
- `guidelines/BuildTests.md` §6 states the rule the guard enforces, with the CI measurement behind it.
- `openspec/specs/architecture-test-suite/spec.md` — "A green run reports what it verified" now requires the
  classified count to be read from the source set, carries the amended scenario and adds the scenario the guard
  names.
