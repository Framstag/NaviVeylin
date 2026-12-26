# Gate attribution — the failing step this change does not touch

The run's one gate measurement, quoted verbatim from `gate.log` (last line) — not re-run:

```
LOOP-GATE: tests=67 failures=1 errors=0 (bash tools/check-gate-coverage.sh 14s, ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 22s, ./gradlew :app:assembleMobileDebug --no-build-cache 6s, bash tools/gen-feature-list.sh --check-classification 8s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 0s, tools/check-doc-routes.sh 2s, tools/tests/check-doc-routes-selftest.sh 17s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 9s, tools/tests/check-rule-routes-selftest.sh 12s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 1s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 2s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — base-red: bash tools/check-gate-coverage.sh:1, ./gradlew :app:assembleMobileDebug --no-build-cache:1, tools/tests/check-rule-routes-selftest.sh:5
```

## The failing case

The one step not marked base-red is `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`; its single
failure (gate.log lines 214–225):

- `StructureReportTest > greenRunPrintsFigures` —
  `java.lang.AssertionError: every declaration row must be read: rows=65 files=944 exemptions=6 rules=12 extent=15 expected:<64> but was:<65>`
  at `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt:27`.
- Result XML copied beside this file: `TEST-com.naviveylin.architecture.StructureReportTest.xml`
  (`tests="3" failures="1" timestamp="2026-12-26T22:25:43.643Z"`).
- The same step also carries `:app` compile errors (`MapCanvasScreenModalBands.kt` / `SearchDialogPoiResults.kt`,
  unresolved `CandidatePickerSheet` / `SearchDialog` / `MiniMap` / `verifiedAreaFit`) — the identical failure the
  gate itself measures at base and marks `base-red: ./gradlew :app:assembleMobileDebug --no-build-cache:1`.

## Why the case was red before this work and stays red after it

The case's inputs are byte-identical at the run's base (`5643bf9ceaa79d3a865771cdb1d69548dc3afb54`) and at the
gate's head (`68d7b10a37dca5af5b1ce16f9d82c779e9a52d16`), so the same deterministic assertion produces the same
failure on both trees:

- `git diff 5643bf9ceaa7..68d7b10a3 --stat` (merge-base = the base) — 17 files: `core/src/main/java/com/naviveylin/core/guidance/ManoeuvreTurnTypes.kt`,
  `core/src/test/java/com/naviveylin/core/guidance/RemainingMetersTest.kt` and this change's `openspec/` artifacts.
  Nothing under `architecture/` is touched.
- `git diff 5643bf9ceaa7..68d7b10a3 -- architecture/structure.tsv` and
  `git diff 5643bf9ceaa7..68d7b10a3 -- architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt`
  are both empty; `git show 5643bf9ceaa7:architecture/structure.tsv` carries 65 data rows (non-blank, non-`#`),
  exactly as the worktree file does, and `git show 5643bf9ceaa7:…StructureReportTest.kt` asserts `64`.
- The 65th row is not this run's: `fe36d1ff0e30574df6fda7504ff9e7a08970fe9f` ("wip: app-platform-map-s-search-half-leaves-th
  (#1663)") took `architecture/structure.tsv` from 64 to 65 rows (`git show fe36d1ff0^:…` → 64, `git show fe36d1ff0:…` → 65),
  is an ancestor of the run's base (`git merge-base --is-ancestor fe36d1ff0 5643bf9ceaa7` exits 0), and left the
  expectation at 64. The same WIP migration is what leaves the `:app` imports above unresolved — all of it
  pre-existing at base.

The change therefore cannot have caused the red (it edits neither the declaration nor the test) and does not answer
for fixing it (that is the half-finished #1663 migration's delta); it stays red after the change for the same reason
it was red before it.

## What this change answers for

Its affected cases, green on the applied change (XMLs in this directory and copied in the item's evidence):

- `evidence/red-on-head.xml` — `RemainingMetersTest tests="4" failures="2" timestamp="2026-12-26T21:35:05.678Z"`
  (red on HEAD, the two fallback cases).
- `evidence/green-after-fix.xml` — `tests="4" failures="0" timestamp="2026-12-26T21:35:23.161Z"`.
- `evidence/revert-red.xml` — `tests="4" failures="2" timestamp="2026-12-26T21:35:34.819Z"` (revert-check) and
  `evidence/revert-restored.xml` — `tests="4" failures="0" timestamp="2026-12-26T21:35:45.158Z"`.
