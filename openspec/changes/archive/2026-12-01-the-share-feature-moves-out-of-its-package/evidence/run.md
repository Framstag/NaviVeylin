# Evidence — The share feature moves out of its own package

Item #1052 (epic #1049). Branch `fix/issue-1052-migrate-the-share-package`, base commit
`02626205`, worktree `.pi/worktrees/impl1052`.

Route: `LOOP-ROUTE: guidelines/Structure.md §5`

## What the change is

The one declaration row `app  com.naviveylin.share  feature  share  …` was false for half its contents:
`SharedLocationParser.kt` imports `android.content.Intent`, which a `feature` row may not do. The package is now
the two kinds the five-kind rule asks for — `feature/share` (the handler, the pure request/outcome vocabulary) and
`platform/share` (the intent parser) — the declaration carries one row for each, and the day-one baseline entry
that exempted the parser is retired.

## Files

| what | count |
|---|---|
| declaration rows (one row split into two; no package is enumerated in prose) | 2 added, 1 removed |
| moved or new sources | 3 (`feature/share/SharedLocationHandler.kt`, `feature/share/SharedLocationOutcome.kt`, `platform/share/SharedLocationParser.kt`) |
| moved test sources | 2 |
| import sites rewritten | 66 |
| baseline entries retired | 1 |
| changed paths in the tree (`git status --short`) | 75 |

## The gate

```
./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
```

`BUILD SUCCESSFUL in 6m 56s` on the archived tree (exit 0, 171 tasks, `0` failing cases); the run taken on the
pre-archive tree before the archive was `BUILD SUCCESSFUL in 8m 11s` with the same tally. Log: `gate.log`.

The two runs differ only in the change directory's name — the archive is a rename, which is why the declaration,
the sources and every figure read the same before and after it.

Nine test tasks executed:

```
:app:test          :app:testAutomotiveDebugUnitTest  :app:testMobileDebugUnitTest
:auto:test         :auto:testDebugUnitTest
:core:test         :core:testDebugUnitTest
:architecture:test :architecture:testClasses
```

Per-module tallies, summed from the JUnit XML the run wrote (`*/build/test-results/TEST-*.xml`):

```
app:          suites=660  tests=4650  failures=0  errors=0  skipped=0
auto:         suites=102  tests=1001  failures=0  errors=0  skipped=0
core:         suites= 70  tests= 681  failures=0  errors=0  skipped=0
architecture: suites= 12  tests=  38  failures=0  errors=0  skipped=0
              total      tests=6370  failures=0  errors=0  skipped=0
```

### The exclusion, stated rather than implied

`-PjvmTestsOnly` — the gate covers the three modules' JVM unit-test sources and the structure check, and drops the
native/SBOM tasks. The change moves Kotlin sources between packages and moves no behaviour, so no instrumented or
on-device step is owed (design, Verification). Nothing else was excluded.

### Two environment facts the run met

1. The worktree's `app/src/main/cpp/libosmscout` gitlink was empty, so `OSMScoutClient.java` failed to resolve 47
   native types. `git submodule update --init app/src/main/cpp/libosmscout` resolved it (65 files); the compile
   after it was green.
2. The host's JDK temporary directory is a small tmpfs that was full, so the first two gate attempts failed
   everywhere with `java.io.IOException: Der zugewiesene Plattenplatz (Quota) ist überschritten` — in
   `DiagnosticsLog*`'s own `FileOutputStream` and in Robolectric's/conscrypt's native extraction, before any case
   of this change ran. `TMPDIR` alone did not move it (the test JVMs kept the old value); the run that is recorded
   here was taken with the daemon stopped and `JAVA_TOOL_OPTIONS=-Djava.io.tmpdir=<worktree>/.tmp` set, which the
   test workers inherit. That is the only difference between this run and the ones that failed, and the failures
   were class-wide across all four modules rather than confined to a package this change touches.

## Falsification — the declaration's own invariant

One mutation, red asserted, file restored byte-for-byte, green again.

- **Red.** `architecture/structure.tsv` row `app  com.naviveylin.platform.share` kind `platform` → `feature`
  (`sha256 9a321be32f975846e5837028b4b09ae1c8d41a9afa2d5e1b903833ef68e68997`).
  `./gradlew :architecture:test -PforceTests --no-build-cache` → `BUILD FAILED in 7s`, 38 tests completed,
  1 failed:

  ```
  StructureReportTest > greenRunPrintsFigures FAILED
      java.lang.AssertionError: the project's own tree must pass the check: rows=35 files=868 exemptions=44 rules=10
      app/src/main/java/com/naviveylin/platform/share/SharedLocationParser.kt is declared 'feature' and imports
        android.content.Intent, which 'feature imports no Android type' forbids
      app/src/main/java/com/naviveylin/platform/share/SharedLocationParser.kt is declared 'feature' and imports
        com.naviveylin.feature.share.SharedLocationOutcome, which 'feature imports another feature' forbids
      app/src/main/java/com/naviveylin/platform/share/SharedLocationParser.kt is declared 'feature' and imports
        com.naviveylin.feature.share.SharedLocationRequest, which 'feature imports another feature' forbids
  ```

  Log: `falsification-red.log`. The failure is the invariant this change is written to satisfy — the Android import
  a `feature` row refuses — and it names the moved file, not a neighbour.
- **Restore.** Row back to `platform`; `sha256 e6e7bc35c0b55f88c1f39bb4f27fd449a637bf5623ec1b4fc1ed4d7417163d5c`,
  byte-for-byte the pre-mutation file.
- **Green again.** `./gradlew :architecture:test -PforceTests --no-build-cache` → `BUILD SUCCESSFUL in 6s`, exit 0.
  Log: `falsification-green.log`.

## The figures

The green run reports `rows=35 files=868 exemptions=44 rules=10`, asserted by
`StructureReportTest#greenRunPrintsFigures`:

- rows 34 → **35** — one row split into two, not a row added;
- files 867 → **868** — the new `feature/share/SharedLocationOutcome.kt`;
- exemptions 45 → **44** — the retired baseline entry (day-one 14 + feature rules 22 + mirror rows 8);
- rules 10 — unchanged.

## The archive

The change was opened dated — `2026-12-01-the-share-feature-moves-out-of-its-package` — and **renamed before it was
archived**: the loop keeps a change under its own name (`<family>/<name>/`) while it is open and under a dated name
once it is finished (`<family>/archive/<date>-<name>/`, `tools/loop/lib.sh`'s `loop_change_path`, and
`LOOP_CHANGE_ARCHIVE_PREFIX` in `tools/loop/loop.conf` strips that one prefix so the tree reads the same either
way). A change that already carried a date would have been archived as `2026-12-01-2026-12-01-…`, which no prefix
strip undoes.

So: `the-share-feature-moves-out-of-its-package` → `openspec archive --yes` → 
`openspec/changes/archive/2026-12-01-the-share-feature-moves-out-of-its-package`. The change declares
`skip_specs: true` and carries no `specs/` delta, so no capability spec merges and no `tools/feature-list/specs.json`
line is owed — `bash tools/gen-feature-list.sh --check-classification` reports `delta spec ids: 0`.

`bash tools/loop/evidence-check.sh <change> --root .` was run before the archive and passed all six checks (C1 5
§references, C2 5 tallies confirmed, C3 none cited, C4 none owed, C5 358 `file:line` resolved, C6 1 of 1 route
resolved). `bash tools/check-openspec-hygiene.sh` and `openspec validate … --strict` both pass.

The gate's own temp directory (`.tmp/`, the JDK temp redirect the two environment notes above describe) was scratch
and was removed after the gate; it is untracked and no source the check reads.
