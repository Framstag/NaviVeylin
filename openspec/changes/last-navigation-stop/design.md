# Design — last-navigation-stop

## Context

`NavigationEngine` (`app/src/main/java/com/naviveylin/navigation/NavigationEngine.kt`) owns the one navigation
session both surfaces read. `NavigationState` (`core/src/main/java/com/naviveylin/core/guidance/NavigationState.kt`)
carries `destLat`, `destLon`, `destinationName` and the latest `NavigationPosition` (`position`), whose
`lat`/`lon`/`accuracy` come from the native engine; `_positionFlow` carries the same estimate. Every stop path
ends in `NavigationEngine.stopNavigation()` (L596), which currently resets `_state.value = NavigationState()`
(L611) and `_positionFlow.value = null` (L614) — after that the place is gone.

Stop paths reaching `stopNavigation()`: phone stop button (`MapCanvasScreenContent`), the ongoing
notification (`NavigationNotificationService`), the car `NavigationManager` stop button
(`NavigationController`), and the car session end (`NavigationSession.onDestroy` via
`endNavigationAfterArrival`, `NavigationSessionSeams.kt:207`). The last one currently stops only after
arrival (spec: `auto/navigation-view`); an unplug before arrival keeps navigation running on the phone.

Storage precedent: `SearchHistoryRepository` (`app/src/main/java/com/naviveylin/searchaddress/SearchHistoryRepository.kt`)
— `@Singleton`, JSON file under `filesDir/maps/`, atomic temp+rename, `Mutex`, `Dispatchers.Default` test
hook, `StateFlow`. `:auto` reads such stores through a `:core` port implemented in the app module's
`AutoServiceModule` (same shape as `AutoSearchHistoryProvider`).

Phone suggestion rows: `SearchDialog.kt` `SuggestionsSection` (L433) — recent-search chips, favorite rows,
Current Location row. Car rows: `SearchScreenMapper.kt` (`buildModeRows`, `buildHistoryRows`).

## Goals / Non-Goals

**Goals:**

- One record of the last navigation stop (point, radius, stop time, name), written before the engine clears
  its state, kept at most 24 hours, shared by phone and car.
- Uncertainty area from the last available fix's reported accuracy, with a 50 m fallback and a textual hint
  when accuracy is unknown.
- One suggestion row on each surface (phone empty-Places query, car empty-query template) opening the
  existing details path.
- Car session end (unplug) always stops navigation and records the stop.

**Non-Goals:**

- History of several stops, saving/favouriting/renaming the stop, export or sharing.
- Recording anything while no navigation is active.
- Native/JNI changes — the fix and its accuracy already cross the bridge.

## Decisions

### D1 — Record in `NavigationEngine.stopNavigation()`, not in each surface

Alternatives: (a) each surface (phone stop button, notification service, car screens) calls the repository
when it stops; (b) the engine's single stop method records the state it is about to clear.

Chosen (b): the engine is the one place that still holds the last `NavigationPosition` and the destination
name, and all stop paths funnel through `stopNavigation()` (including the car session end after the change in
D7). Per-surface calls would miss the notification, the car `NavigationManager` and the session-end stop and
would let surfaces disagree on the point. `stopNavigation()` copies `position` (or `_positionFlow.value`) and
`destLat/destLon/destinationName` into a plain record synchronously, then launches the repository write on
the engine's scope/dispatcher, then resets the state as today.

### D2 — The recorded point is the last available fix, not the planned destination

Alternatives: (a) the planned destination point (`destLat`/`destLon`); (b) the current GPS fix only, skipping
recording when no fix exists; (c) the most recent fix the session received, falling back to the destination
point with unknown accuracy when the session held none.

Chosen (c). For "find the parked car", the actual stop position (where the car stands) is what matters, and it
differs from the planned endpoint when the driver parks beside it. A fix lost in a parking structure must not
lose the record, so the last received fix is kept ("last available fix"), and only a session that never had a
fix falls back to the destination point flagged unknown accuracy. `NavigationPosition.accuracy` is negative
when unknown — that is the unknown case.

### D3 — Uncertainty radius is the fix's reported accuracy, rounded for display

Alternatives: (a) fixed 50 m radius always; (b) reported accuracy rounded for display, rendered as an
"accuracy unknown" textual hint when the value is unknown; (c) reported accuracy grown with the fix's age.

Chosen (b). The reported accuracy is the platform's own uncertainty around the stored point and needs no
invented model; a fixed radius would overstate a 5 m fix and understate a 47 m one. Rounding (47 m -> 50 m)
keeps the row readable, and rounding is display-only — the record keeps the raw metres so a circle is drawn at
the true radius. Unknown accuracy (negative) uses the 50 m fallback plus the textual hint the owner asked for;
no age-growth term, because the fix's age is not stored in `NavigationPosition` and the hint already tells the
driver the place is approximate.

### D4 — JSON file store in `searchaddress` on the existing structure row

Alternatives: (a) a new package `com.naviveylin.feature.laststop` (requires a new `architecture/structure.tsv`
row, a new glossary scope and a declaration pass); (b) Room or another database table (schema migration for one
short-lived row); (c) a small JSON file in `filesDir/maps/last_navigation_stop.json` beside
`SearchHistoryRepository` in the existing `com.naviveylin.searchaddress` platform package.

Chosen (c): one record, one file, the same atomic write and dispatcher pattern already tested for the search
history, no new package or migration. `:auto` reaches it through a `:core` port (e.g.
`LastNavigationStopProvider`) implemented in `app/.../di/AutoServiceModule`, the same seam the car uses for the
history store. Threading: all file I/O on `Dispatchers.Default` behind a `Mutex`, exposed as a `StateFlow`;
the write is launched from the main thread after the synchronous copy, never blocking a stop.

### D5 — Expiry: 24 hours from stop time, checked on load and on read, file deleted

Alternatives: (a) a periodic sweeper that deletes expired records; (b) evaluation on load and on every read,
deleting the stored file when expired; (c) hiding expired records in the UI only.

Chosen (b): there is no background worker to own a sweep, and hiding in the UI would leave the coordinate on
disk indefinitely, contrary to the data-protection reason for the window. The repository's read compares
`System.currentTimeMillis() - stoppedAt` against 24 h, returns null and removes the file when expired; `load()`
does the same at startup. Time is wall-clock epoch millis, matching search history's timestamps.

### D6 — One row each surface, both opening the existing details path

Alternatives: (a) a row that starts navigation directly on tap; (b) a row that only centres the map; (c) a row
in the empty-query suggestion list that opens the existing location details (phone detail sheet / car
`DetailsScreen`) offering Show and Navigate.

Chosen (c). It reuses the favorite-selection path on the phone (`MapCanvasViewModel.onFavoriteSelected`) and
the car `DetailsScreen`, so the driver chooses between looking at the place and navigating to it without a new
action surface, and both variants get the same hierarchy. The row sits above the favorite rows on the phone
(newest/most relevant context) and among the empty-query rows on the car; typing hides it and clearing
restores it like the other suggestions. Labels come from shared string resources in `:core` (or the app/auto
string sets with a parity test) — same name, date/time format and radius wording, including the unknown-accuracy
hint.

### D7 — Car session end always ends navigation

Alternatives: (a) keep the shipped after-arrival rule and record the stop only for explicit stops; (b) end
navigation on every car session end and record the stop, whatever the arrival state.

Chosen (b): the owner's requirement is that unplugging the projecting phone is a navigation stop and must
record the parking place. The change replaces `endNavigationAfterArrival` with an unconditional session-end
stop (`NavigationSession.onDestroy`), keeping the host teardown ordering and the single-guarded-call
confinement so no fault escapes the lifecycle callback. Cost: a phone passenger who unplugs mid-route loses
live guidance — accepted, and the user interprets what the stop record means.

### D8 — Diagnostics without coordinates

The engine and repository log a coordinate-free line (record present, age in hours, radius in metres) through
the existing diagnostics channel; no latitude/longitude is logged, matching the build's coordinate gate
(`guidelines/Logging.md` §2). The circle is drawn through the existing overlay/marker drawing path (Compose
overlay on phone, preview renderer on car), reusing `LocationMarkerOverlay`'s meters-per-pixel circle
arithmetic where possible.

### D9 — Verification

Unit tests: repository (TTL, replacement, persistence, load/read expiry) with the shared test dispatcher
pattern; display rounding and unknown-accuracy hint; label parity across surfaces; engine recording tests in
`LastNavigationStopRecordingTest`; `SessionEndArrivalDecisionTest` updated for before-arrival stopping.
Compose/UI tests: `SearchPanelComposeTest` row cases; `SearchScreenMapperTest`/`SearchScreenLastStopTest` car
row cases; overlay circle test. On-device: phone emulator (nav to a place, stop, open search, read row text
from UI dump, screenshot + `pixel-check` for the circle), AA/AAOS emulator or head unit (start nav, destroy
session before arrival, confirm nav stops, open car search, read row, screenshot/preview circle) — the row
text and pixels settle the visual claim; logcat confirms no coordinate. Revert-checks: mutating the TTL
predicate, the unknown-accuracy fallback, the recording call and the session-end predicate each makes its
named case fail.

## Risks / Trade-offs

- **Unplug-before-arrival behaviour change** may surprise a user who expected guidance to continue on the
  phone; rollback is reverting the session-end predicate and the requirement text.
- **Stale last fix** (e.g. lost signal in a garage) is covered by the reported accuracy and the unknown hint,
  but the true position may still lie outside the circle; the wording says "around this location", not an
  exact spot.
- **Clock changes** affect the 24 h arithmetic; same exposure as search-history dates, and a record from a
  future clock could live longer — not worth a monotonic-time store for one row.
- **New row competes for car list capacity** (`car-list-row-limit`): one row per live record, never paged, so
  the existing row-capacity handling for mode/history rows must count it.
- **Structure/glossary gates**: new public types must satisfy `architecture/structure.tsv` and
  `tools/check-glossary.sh`; placing them in the existing `searchaddress` package avoids a new scope row.

## Open decisions

none
