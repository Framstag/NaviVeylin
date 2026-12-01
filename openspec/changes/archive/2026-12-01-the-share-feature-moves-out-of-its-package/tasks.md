# Tasks — The share feature moves out of its own package

Item #1052 (epic #1049). Parent capabilities: `package-structure` (*A source file belongs to exactly one kind*,
*a platform package mirrors a feature*) and `architecture-test-suite` (*The baseline is shrink-only*, *A green run
reports what it verified*).

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the two packages

- [x] 1.1 Replace the `com.naviveylin.share` row in `architecture/structure.tsv` with the two rows
  `app<TAB>com.naviveylin.feature.share<TAB>feature<TAB>share<TAB>concept,port` and
  `app<TAB>com.naviveylin.platform.share<TAB>platform<TAB>share<TAB>concept,port,feature/share`, and record the
  split in the file's own comment block. Parent spec: `package-structure` — The structure declaration is the single
  machine-readable description. Verify: `grep -vc '^#\|^$' architecture/structure.tsv` answers 35, and no row
  names `com.naviveylin.share`.
  — Done. `rows=35`; `grep -rn 'com\.naviveylin\.share\.' app auto core` finds 0.
- [x] 1.2 Move `SharedLocationHandler.kt` to `feature/share/` and `SharedLocationParser.kt` to `platform/share/`,
  and extract `SharedLocationRequest` + `SharedLocationOutcome` from the parser into a new
  `feature/share/SharedLocationOutcome.kt` (design D2). Parent spec: `package-structure` — A source file belongs
  to exactly one kind. Verify: `./gradlew :app:compileMobileDebugKotlin -PjvmTestsOnly` succeeds, and
  `grep -c '^import android' app/src/main/java/com/naviveylin/feature/share/*.kt` answers 0.
  — Done. Both `feature/share` files answer `0` Android imports; the three modules' unit-test sources compile
  (task 2.3, `BUILD SUCCESSFUL in 2m 14s`). The parser keeps the `DeepLinkParser`/`DeepLinkResult`/
  `ShortLinkResolver` delegation it had and reads its own vocabulary from `com.naviveylin.feature.share` — the one
  edge its `platform` row declares, and the check's green run proves the edge legal (task 4.1).

## 2. Update every importer

- [x] 2.1 Rewrite every `com.naviveylin.share.*` import to its new package across `app`, `auto` and `core`,
  including the two moved test sources. Parent spec: `package-structure` — A source file belongs to exactly one
  kind. Verify: `grep -rl 'com\.naviveylin\.share\.' app auto core --include='*.kt' --include='*.java'` finds
  nothing (66 files before the move).
  — Done. 66 files rewritten; `grep -rn 'com\.naviveylin\.share\.' app auto core | wc -l` answers 0.
- [x] 2.2 `app/src/test/java/com/naviveylin/ui/settings/SettingsSurfaceTest.kt` is one of the 66; its import line
  is the only edit there (design D5). Verify: `git diff --name-only app/src/test/java/com/naviveylin/ui/settings/`
  names that file and no other.
  — Done. That file and no other.
- [x] 2.3 Compile the three modules' unit-test sources: `./gradlew :app:compileMobileDebugUnitTestKotlin
  :auto:compileDebugUnitTestKotlin :core:compileDebugUnitTestKotlin -PjvmTestsOnly`. Verify: BUILD SUCCESSFUL.
  — Done. `BUILD SUCCESSFUL in 2m 14s` (the worktree's `libosmscout` gitlink had to be initialised first; see
  `evidence/run.md`).

## 3. Retire the entry

- [x] 3.1 Delete the `SharedLocationParser.kt` entry from `architecture/baseline.tsv` and record the drop in its
  comment block. Parent spec: `architecture-test-suite` — The baseline is shrink-only. Verify:
  `grep -vc '^#\|^$' architecture/baseline.tsv` answers 44, and the green run's outstanding-exemption figure is
  44.
  — Done. `baseline=44`; the green run reports `exemptions=44`.
- [x] 3.2 Set the figures in `StructureReportTest.greenRunPrintsFigures` from the run's own summary line
  (design D4): rows 34 → 35, files 867 → 868, exemptions 45 → 44, and the comment that counts the feature rules'
  entries 23 → 22. Parent spec: `architecture-test-suite` — A green run reports what it verified. Verify:
  `./gradlew :architecture:test -PforceTests --no-build-cache` succeeds and prints
  `rows=35 files=868 exemptions=44 rules=10` in the assertion message before the fix and nothing after it.
  — Done, and the "before the fix" half is the record: the run against the moved tree but the unupdated test read
  `AssertionError: … rows=35 files=868 exemptions=44 rules=10 expected:<34> but was:<35>`. The fixed test passes.

## 4. Gate

- [x] 4.1 Run the gate over the modules the move can reach, both flavors'
  unit-test sources plus the structure check:
  `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`. Parent spec: `architecture-test-suite` — The
  check is part of a gate run. Verify: a green run; its summary names the test tasks executed, and the exclusion
  (`-PjvmTestsOnly`, no native build in the worktree) is stated in the change's evidence rather than implied.
  No instrumented or on-device step: the change moves no behaviour (design, Verification).
  — Done. `BUILD SUCCESSFUL in 8m 11s`, 171 tasks, `0` failures; the nine test tasks executed and the per-module
  tallies are in `evidence/run.md`, the log in `evidence/gate.log`.

## 5. Falsification

- [x] 5.1 One revert-check for the declaration's own invariant (design, Verification): mutate the
  `platform/share` row's kind in `architecture/structure.tsv` from `platform` to `feature`, run
  `./gradlew :architecture:test -PforceTests --no-build-cache`, and confirm
  `StructureReportTest#greenRunPrintsFigures` fails on "the project's own tree must pass the check" for the
  parser's `android.content.Intent` import; restore the row byte-for-byte and re-run forced green. Verify: the red
  case, the restore's hash and the green re-run are recorded in the change's evidence.
  — Done. Red: `BUILD FAILED in 7s`, `StructureReportTest > greenRunPrintsFigures FAILED`, naming
  `app/src/main/java/com/naviveylin/platform/share/SharedLocationParser.kt is declared 'feature' and imports
  android.content.Intent, which 'feature imports no Android type' forbids`. Restored to
  `sha256 e6e7bc35c0b55f88c1f39bb4f27fd449a637bf5623ec1b4fc1ed4d7417163d5c`, green re-run
  `BUILD SUCCESSFUL in 6s`. Logs: `evidence/falsification-red.log`, `evidence/falsification-green.log`.
