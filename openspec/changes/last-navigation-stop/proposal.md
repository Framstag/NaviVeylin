# Proposal — last-navigation-stop

## Why

After navigating to a destination and parking, the driver wants to find the parking spot again later.
The app already stores search text (`SearchHistoryRepository`) and favorites, but nothing survives a
navigation stop: the engine's `NavigationState` — destination and last `NavigationPosition` — is cleared by
`NavigationEngine.stopNavigation()`. On Android Auto projection an unplug before arrival also keeps navigation
running (spec: `auto/navigation-view` — "Navigation ends when the car session ends after arrival"), so parking
and unplugging can leave guidance running and records no place at all.

The stop location is personal data, so it is kept only for a short, declared window (24 hours) and then
deleted from storage.

## What changes

- **One short-lived record** of the last navigation stop: the last available position fix (latitude,
  longitude, reported horizontal accuracy), the stop's wall-clock date and time, and the destination name
  when known. Written at every navigation stop — explicit stop on phone, notification stop, car
  `NavigationManager` stop, and Android Auto session end (unplug) — before the engine clears its state. A later
  stop overwrites the record. When the session held no fix, the planned destination point is recorded with
  unknown accuracy.
- **A 24-hour window**: a record older than 24 hours is not offered and is deleted from the stored file on
  load and on every read.
- **An uncertainty area, not only a point**: the record carries the last fix's reported horizontal accuracy
  as its radius in metres, rounded for display (47 m reads as 50 m), and a circle of that radius is drawn
  around the location. Unknown accuracy falls back to 50 m and shows a textual hint that the accuracy is
  unknown.
- **Phone**: one row in the empty-Places suggestions of the search dialog (`SearchDialog.SuggestionsSection`),
  above the favorite rows, showing the stop name, date and time, and the radius wording. Tapping it opens the
  location details sheet with Show and Navigate (the favorite-selection path).
- **Android Auto**: one row in the empty-query suggestions of the car search template
  (`SearchScreenMapper`), worded from the same shared labels; tapping it opens the destination details screen
  with Show on map and Navigate to.
- **Android Auto session end always stops navigation**: the car session end ends active navigation whether or
  not the destination was reached, so unplugging records the stop. The existing after-arrival rule is
  replaced (spec: `auto/navigation-view`).
- Diagnostics and logs about the record carry no coordinate: presence, age and radius only.

## Scope

Both surfaces — phone search dialog and Android Auto car search template — from one shared store. Not a
AAOS-only or phone-only feature.

## Impact

Files and modules:

- `app/src/main/java/com/naviveylin/searchaddress/LastNavigationStopRepository.kt` (new store, beside
  `SearchHistoryRepository`, same JSON/atomic-write/dispatcher pattern)
- `app/src/main/java/com/naviveylin/navigation/NavigationEngine.kt` (record in `stopNavigation()` before
  `_state.value` and `_positionFlow.value` are cleared)
- `core/src/main/java/com/naviveylin/core/...` (shared record/display types, labels, and the car-facing port)
- `app/src/main/java/com/naviveylin/di/AppModule.kt`, `AutoServiceModule.kt` (DI; car port implementation)
- `app/src/main/java/com/naviveylin/searchsurface/SearchDialog.kt`,
  `app/src/main/java/com/naviveylin/mapcanvas/MapCanvasScreenModalBands.kt`,
  `app/src/main/java/com/naviveylin/mapstate/MapCanvasViewModel*.kt` (phone row, expiry read, details path)
- `auto/src/main/java/com/naviveylin/auto/search/SearchScreenMapper.kt`, `SearchScreen.kt` (car row)
- `auto/src/main/java/com/naviveylin/auto/details/DetailsScreen.kt` (details entry and radius circle)
- `auto/src/main/java/com/naviveylin/auto/navigation/NavigationSession.kt`,
  `NavigationSessionSeams.kt` (session end stops navigation unconditionally)
- phone map/details overlay for the radius circle (`app/src/main/java/com/naviveylin/mapoverlay/…`)
- shared string resources for the row labels and the unknown-accuracy hint
- unit/Compose tests under `app/src/test` and `auto/src/test`

Previous specifications changed:

- new capability `last-navigation-stop`
- `search-dialog` — "Places mode suggestions" (MODIFIED: adds the last-stop row)
- `auto/navigation-view` — "Navigation ends when the car session ends after arrival" (REMOVED) replaced by
  "Navigation ends when the car session ends" (ADDED)

Guidelines affected:

- `guidelines/UIPhone.md` §6a (empty Places-query suggestion sources)
- `guidelines/UICar.md` §6b (car empty-query suggestion rows)
- `guidelines/Regulatory.md` §3 (personal data: the 24-hour stop record and its deletion)
- `guidelines/Logging.md` §2 (no coordinates — the new record's diagnostics lines follow it)

Android components: no new manifest component or permission; persistence is app-internal storage only, read
by both surfaces; Android Auto uses the existing `SearchTemplate` and `DetailsScreen` paths.

Native/JNI: none — no native change.

Additive or breaking: the feature is additive; the `auto/navigation-view` change is breaking to the previous
behaviour (unplug before arrival now ends navigation instead of letting it continue on the phone).

Rollback path: remove the record write and the two suggestion rows and the radius overlay, revert the
`auto/navigation-view` requirement and the session-end predicate to the shipped text, and delete
`filesDir/maps/last_navigation_stop.json`; no schema migration is involved.

## Out of scope

- Keeping more than one stop or a history of stops.
- Saving, renaming or favouriting the stop, or sharing/exporting it.
- Background location tracking, or recording anything while no navigation is active.
- Any change to how destinations are chosen or routes are calculated.

surface: both surfaces — `./gradlew :app:testMobileDebugUnitTest :app:testAutomotiveDebugUnitTest :auto:testDebugUnitTest`
