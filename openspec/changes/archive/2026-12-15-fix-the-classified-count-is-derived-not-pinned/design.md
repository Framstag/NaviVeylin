# Design — the classified count is derived, not pinned

## Root cause

`StructureReportTest#greenRunPrintsFigures`
(`architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt:17`) asserts the tree's *current*
source-file count as a literal — `921` at the base (`:27-31`), `923` when the case was written — and repeats the same
literal in the expected summary string (`:43-46`). The count is the one figure in the report that moves whenever an
ordinary change adds or removes a file, so the suite reddens on that commit while the check it verifies passed, and a
real structure refusal becomes indistinguishable from a figure nobody refreshed.

`StructureReport.files` is set from the list the check classified
(`architecture/src/main/kotlin/com/naviveylin/architecture/StructureReport.kt:43`), so the number is already the
source set's; only the test's expectation is a literal.

## The single fix

1. **The figure is derived.** `greenRunPrintsFigures` reads `ProjectSources.sourceFiles().size` — the same source set
   the report classifies — and compares `report.files` against it, instead of a typed number. The call is a *second*
   reading on purpose: the report is built from the first, so a report that silently drops, dedupes or filters a file
   the source set holds still fails the case.
2. **The summary is compared against the report's own fields.** The expected line is built from
   `report.rows`, `files`, `exemptions`, `rules` and `extent`, so the case still refuses a summary that omits a figure
   or prints a different one, without writing a tree size into the file.
3. **The property is guarded.** `theClassifiedFileCountIsNotPinnedToTheTree` reads this test source and refuses
   (a) a numeric literal compared against `report.files` and (b) a `files=<digits>` literal, so the next person who
   "fixes" the case by typing the current count is refused in seconds rather than by a red `main`.

No production file changes: `StructureReport`, `ProjectSources`, `StructureCheck` and the declaration are untouched,
and the check's verdict is not altered by this change.

## Blast radius

- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` — one case rewritten (two
  assertions), one case added, its KDoc extended.
- `guidelines/BuildTests.md` §6 — one rule bullet, so the constraint the guard enforces is the one the guideline
  states.
- `openspec/specs/architecture-test-suite/spec.md` — one requirement modified: one scenario amended, one added.
- Nothing else: no fixture, no engine, no shell suite, no declaration row, no baseline entry.

## Rollback

Revert the commit. The guard case, the derived assertion and the guideline bullet move together; the base tree is
unchanged by the change and needs no repair.

## Alternatives the evidence eliminated

- **Replace `921` with today's number.** The issue's own refusal: the case is red again on the next commit that adds
  or removes a file, and the real refusal keeps reading as a stale figure. It also hides which of the two happened.
- **Keep the literal and refresh it in CI.** Same defect one step later, with a pipeline change as well.
- **Assert `report.files` against the very list handed to `of()`.** A tautology inside one call: it cannot fail even
  when `of()` stops counting a file, so it is a count and not a refusal.
- **Take the expected count from `architecture/structure.tsv`.** The declaration enumerates packages and their grants,
  not the source files; it carries no figure this case could check.
