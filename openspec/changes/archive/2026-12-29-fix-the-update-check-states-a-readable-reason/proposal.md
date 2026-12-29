# The update check states a readable failure reason

## Why

Issue **#1793**: the device showed `The update check did not complete: CleartextBlocked` — a Kotlin
class simple name, not an actionable reason. In the tree today `MapUpdatesSection.kt:107` formats
`state.lastAttemptFailure` with `it.javaClass.simpleName`, while the resources already carry
`updates_check_failed` and the unused `updates_check_failed_unknown` (`app/src/main/res/values/strings.xml:257`).
The same `RepositoryFailure` cases are already mapped to localized text for the source test
(`app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerScreen.kt:535`).

**Root cause — one mechanism.** The update check's failure banner interpolates the failure object's class
name into `updates_check_failed` instead of mapping each `RepositoryFailure` case to a localized reason,
so a user sees `CleartextBlocked`, `HttpStatus`, `TransportFailed`, `MalformedUrl` or `UnsupportedSchema`.

**Red test**: `MapUpdatesSectionTest.aCheckFailureStatesEachRepositoryFailuresLocalizedReason` and
`MapUpdatesSectionTest.anUnmappedCheckFailureFallsBackToTheGenericMessage` fail on HEAD — XML
`tests="9" failures="2"` (timestamp `2026-12-29T11:07:47.915Z`), `evidence/red-mapupdatessection-before.xml`.

**Owning requirement**: `map-updates` — "The user can run the check on demand", scenario "A manual check
that cannot complete is reported as such" (`openspec/specs/map-updates/spec.md:63`).

**Owning guideline section**: `guidelines/UI.md` — all user-facing text lives in Android string resources,
English default and German fully supported.

LOOP-ROUTE: guidelines/UI.md §10

## What Changes

- `MapUpdatesSection` maps `CleartextBlocked`, `MalformedUrl`, `HttpStatus`, `TransportFailed` and
  `UnsupportedSchema` to localized reason strings, and falls back to `updates_check_failed_unknown` for the
  remaining cases instead of printing `javaClass.simpleName`.
- Five new reason strings are added to both `res/values/strings.xml` and `res/values-de/strings.xml`.
- `MapUpdatesSectionTest` gains one case covering every mapped failure and the fallback, and the existing
  check-failure case uses the `RepositoryFailure` import.

Surface, taken with the command that produced it: `tools/look.sh 'updates_check_failed' --path app/src` →
**5 matches in 3 files** (one composable call site and two locale string tables); the delta adds **5**
strings in each locale, maps **1** call site and adds **2** test cases, with 0 fixtures realigned.

## Impact

- Affected capability: `map-updates` ("The user can run the check on demand").
- Affected files: `app/src/main/java/com/naviveylin/platform/mapmanager/MapUpdatesSection.kt`,
  `app/src/main/res/values/strings.xml`, `app/src/main/res/values-de/strings.xml`,
  `app/src/test/java/com/naviveylin/platform/mapmanager/MapUpdatesSectionTest.kt`.
- Rollback: revert those four files; nothing else depends on the new string keys.
