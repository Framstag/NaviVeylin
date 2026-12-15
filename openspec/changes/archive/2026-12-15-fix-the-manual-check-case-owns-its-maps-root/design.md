# Design — the manual-check case owns its maps root

## Root cause

`MapUpdatesTest` writes and asserts inside `context.filesDir/maps`
(`app/src/test/java/com/naviveylin/data/MapUpdatesTest.kt:480`), the root `MapStorageManager` resolves
(`app/src/main/java/com/naviveylin/data/MapStorageManager.kt:20-22`). Because the class carries no `@Config`,
Robolectric instantiates the manifest-declared `NaviVeylinApp` and runs its `onCreate` before the case body
(`app/src/test/java/com/naviveylin/NaviVeylinAppStartupLoggingTest.kt:18-23`), and that `onCreate` calls
`mapUpdates.checkIfDue()` (`app/src/main/java/com/naviveylin/NaviVeylinApp.kt:63`). `checkIfDue()` launches on
`Dispatchers.IO` (`app/src/main/java/com/naviveylin/data/MapUpdates.kt:68,101-104`) and calls
`sweepStagingLeftovers()` (`MapUpdates.kt:187-199`) before the throttle is read, so the application's sweep of
`filesDir/maps` is in flight while `aManualCheckLeavesStagingDataAlone` (`MapUpdatesTest.kt:426-437`) creates
`.<name>.incoming` in that tree and asserts it survives. Two writers, one tree, no ordering between them.

## The single fix

Run `MapUpdatesTest` under a plain `android.app.Application`:

```kotlin
@Config(application = Application::class)
```

No process-start check exists in that application, so the class's own `MapUpdates` (scheduled on the test
dispatcher) is the only writer of `filesDir/maps`. Everything else in the class already builds its own
collaborators (`SettingsStorage(context)`, `MapStorageManager(context)`, `FakeRepositoryServer`), and
`DiagnosticsLog` is null-safe before `configureDiagnosticsLog` ("every call is a no-op",
`core/src/main/java/com/naviveylin/core/diagnostics/DiagnosticsLog.kt:40-42`), so the sweep's `DiagnosticsLog.log`
call in the class's own check stays a no-op exactly as it does today.

The assertion gets stronger in the same pass (the issue's requirement): the case writes a partial file into the
staging directory and asserts both the directory and its bytes survive `checkNow()`.

The new case makes the isolation a guard rather than a comment: it asserts the application under the class is
not `NaviVeylinApp`, an absence that is false on the base tree and true after the `@Config` line, so dropping
the line fails a named case instead of silently restoring the race.

## Blast radius

One test file, one class. Six other test classes build `MapStorageManager(context)`
(`MapManagerUpdatesQueueTest`, `MapManagerSourceSwitchPlanTest`, `MapManagerDeleteRepositoryMapTest`,
`MapManagerInstalledRowSourceComposeTest`, `MapManagerStaleNoticeComposeTest`, `MapManagerUpdatesStateTest`);
they share the same root and the same application, but none of them asserts that staging data survives a
process-start sweep, so they are not widened into this change — they are named in the item's report.

## Alternatives the evidence eliminated

- **A per-case temp root, via a `MapStorageManager` that takes the root as a parameter.** It settles the
  mechanism the same way and is the shape the issue suggests, but it changes a production class to fix a test,
  and the recorded decision on the item fixes the change at a test-only edit of about 25 lines in one file.
- **Waiting in `setUp` for the application's sweep to finish** (poll the tree until it stops changing). It keeps
  two writers on one tree and turns a race into a wall-clock wait, which `guidelines/BuildTests.md` §6e forbids.
- **Weakening the assertion** (`assertTrue(true)`-shaped, or asserting only that `checkNow()` did not throw). The
  guarded rule is real and the issue asks for a stronger assertion, not a weaker one.

## Rollback

Revert `app/src/test/java/com/naviveylin/data/MapUpdatesTest.kt`. No production code, no build file and no other
test class depends on the `@Config` line.
