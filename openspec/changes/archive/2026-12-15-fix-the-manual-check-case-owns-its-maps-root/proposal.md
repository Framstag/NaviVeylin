# The manual-check case runs where no process-start check sweeps its maps root

## Why

Issue **#1338**: CI run `48951543873` reddened `:app:testMobileDebugUnitTest` with 2342 tests and 1 failed —
`MapUpdatesTest > aManualCheckLeavesStagingDataAlone FAILED — java.lang.AssertionError: the staging directory
of a possible transfer survives`. The case creates `.<name>.incoming` under the maps root, runs `checkNow()`,
and asserts the directory still exists; `checkNow()` sweeps nothing. It passes alone and in its own class and
was seen red once, in a full-module run.

**Root cause — one mechanism.** The class writes and asserts on the application's own maps root, and the
manifest-declared application starts a sweep of that same root on a background dispatcher before the case body
runs, so a second writer can delete the staging directory inside the case's own window:

- `app/src/main/java/com/naviveylin/NaviVeylinApp.kt:63` — `onCreate` calls `mapUpdates.checkIfDue()`, and
  `onCreate` runs before the body of every Robolectric test that uses the manifest-declared application
  (`app/src/test/java/com/naviveylin/NaviVeylinAppStartupLoggingTest.kt:18-23` states exactly that).
- `app/src/main/java/com/naviveylin/data/MapUpdates.kt:101-104` — `checkIfDue()` launches on
  `ioDispatcher` (default `Dispatchers.IO`, `MapUpdates.kt:68`) and calls `sweepStagingLeftovers()` before
  it looks at the throttle, so the sweep runs whether or not the day's check is due.
- `app/src/main/java/com/naviveylin/data/MapUpdates.kt:187-199` — the sweep deletes **every** directory under
  the maps root whose name `SlotInstall.isStaging` accepts, `.incoming` included.
- `app/src/main/java/com/naviveylin/data/MapStorageManager.kt:20-22` — the root is `context.filesDir/maps`.
- `app/src/test/java/com/naviveylin/data/MapUpdatesTest.kt:480` — the class resolves the *same* path
  (`context.filesDir/maps`), and `MapUpdatesTest.kt:426-437` creates and asserts inside it.

Two writers, one tree: this class has no `@Config`, so it runs under `NaviVeylinApp` and its process-start
check, while its own `MapUpdates` runs on the test scheduler. The losing interleaving — the application's
sweep landing between `Files.createDirectories(staging)` and `assertTrue(Files.exists(staging))` — is what the
full-module run hit. The issue's other candidate (an earlier case's `checkIfDue()` mutating a shared root) is
not the mechanism: Robolectric hands each test its own `filesDir`, so no earlier case's tree survives into this
one; the sweep that races is the one the same test's application started.

**The red case.** `MapUpdatesTest.theProcessStartCheckDoesNotShareThisClassesMapsRoot` asserts the property the
fixture needs — the application under this class starts no update check — with an absence assertion, so it is
red on the base tree (`application is NaviVeylinApp` is true there) rather than a timing race nobody can replay.

**Owning requirement**: `map-updates` — "Leftover staging data is removed on the app-start path only", its
scenario "A check on demand leaves a leftover alone" (`openspec/specs/map-updates/spec.md:325`).

**Owning guideline section**: `guidelines/BuildTests.md` §6b "Teardown, the Compose sandbox and geometry
claims" — the rule that a test releases what it starts: here the process-start component owning long-lived
background work against the tree the case asserts on.

LOOP-ROUTE: guidelines/BuildTests.md §6b

## What Changes

- `MapUpdatesTest` runs under a plain `android.app.Application` (`@Config(application = Application::class)`),
  so no process-start update check shares the maps root the class writes; the class's own `MapUpdates` stays
  the only writer of that tree.
- `aManualCheckLeavesStagingDataAlone` gets stronger, not weaker: it writes a partial file into the staging
  directory and asserts the bytes are still there after `checkNow()`, not only that the directory exists.
- The new case `theProcessStartCheckDoesNotShareThisClassesMapsRoot` guards the isolation, so a later edit that
  drops the `@Config` line fails a named case instead of reintroducing the flake.

Test-only: no production file changes, and the guarded rule ("a check on demand leaves a leftover alone") is
unchanged.

Surface, taken with the command that produced it: `tools/look.sh 'MapStorageManager\(context\)' --path
app/src/test` → **7** test classes build `MapStorageManager(context)`, so all seven write the shared root;
this change isolates **1** of them (1 case added, 1 case strengthened, 0 fixtures realigned) and the other six
are named as a `NOTE` for a later item rather than widened into this one.

## Impact

- Affected capability: `map-updates` (test evidence for "Leftover staging data is removed on the app-start path
  only").
- Affected files: `app/src/test/java/com/naviveylin/data/MapUpdatesTest.kt` only.
- Rollback: revert the file; nothing else depends on the `@Config` line.
