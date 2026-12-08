# Design — the package structure is completed, and the metrics that keep it so

Epic #838. The declarations this change edits are `architecture/structure.tsv` (43 rows) and
`architecture/baseline.tsv` (0 rows); the check is `:architecture`'s `StructureCheck.kt`/`StructureReport.kt`;
the sensor registry is `tools/sensors/sensors.json` (`jq -r '.rows[].id'` → 20 rows before this change, 23
after it).

## D1 — Measure first, move second

Three orderings were considered:

- **Move first, gate later.** Split `:auto` and `:core`, then add the checks. Rejected: the split itself then has
  no verdict behind it, and the split is the change most likely to stop half-done — a half-split package is
  exactly what the extent row must report, and it would not exist yet.
- **Gate only, measure never.** Add the structure-check rules and no sensors. Rejected: the check runs in the
  gate, and a package grows between two gate runs with nothing in between to say so; the epic's own defect was
  found by a census, not by a check.
- **Chosen: sensors first (red on today's tree), then the gate rule, then the moves.** The sensor rows are cheap,
  need no build, and their red is the evidence the epic cites. The gate rule follows so the condition cannot
  reappear while the moves land, and every move's task verifies by naming its own row's figure.

Risk: a new sensor row that is red for 16 items' worth of writes files 4 issues and closes them one by one —
accepted, because that is the report of progress the epic otherwise lacks. Mitigation: the rows carry
`consecutive: 1` so the first measurement is filed, and each move's task quotes its row's figure after the move.

## D2 — Extent and cohesion are two rows, not one comparison

- **Files per row only.** A 34-file package that is one tight component still reads as a blob; a 4-file
  package sprawling over two unrelated concerns reads as fine. Extent alone is the APK metric this project
  already had, one level up.
- **Cohesion only.** Cohesion cannot see 12 files that are each referenced by nothing (`:core`'s 18 unreferenced
  files are invisible to a component share computed over connected sets), and a share is meaningless on a
  3-file package.
- **Chosen: three rows over two subjects.** `package-extent` — production files per declared row,
  `greater-than` 15, fingerprint `(module, package)`, emitted for every row. `package-blob` — largest-component
  share, `greater-than` 0.85, emitted only for a row holding at least 20 files. `package-flat` — the same share,
  `below-floor` 0.60, emitted only for a row holding at least 15 files. The engine's vocabulary carries four
  comparisons (`greater-than`, `below-floor`, `boolean`, `baseline-multiple`), so a *floor on files* cannot be a
  second comparison in one row: it is the metric's own emission guard, declared as the row's `minFiles` field,
  and a row below it is silent rather than healthy. The module-to-source-directory map is the row's `roots` field
  for the same reason: a directory name is a project value, and an engine that named one would stop being
  portable (`tools/check-portability.sh`).

Why the figures — the census of 2026-12-07, re-taken by the rows themselves in
`evidence/sensors-first-run.log`: 38 of the declaration's 43 rows hold production sources. Four are test-only
`shell` rows (`com.naviveylin.test`, `com.naviveylin.i18n`, `com.naviveylin.featurelist`, the JNI stub's
package) and one directory holds no source, and the test trees are out of the scope on purpose —
`app/src/test/java` alone holds 344 files, because a capability's tests outnumber its sources by design, and a
bound counting them would report the test suite's shape as a structural defect. Extent fires on five rows:
`:auto` 85, `:core` 52, `platform.map` 38, `data` 30, `mapsource` 20; the rows immediately below the ceiling are
15 (`core.platform`) and 12 (`feature.navigation`), so 15 is the tightest ceiling that leaves the smaller
capability packages alone and still catches every blob the census found.

The share is the largest connected component over same-package references — file A depends on file B when A's
text carries B's declared top-level type name, which is the edge Kotlin's same-package visibility leaves without
an import to read. Measured: `core.mapsource` 1.000 (20 of 20), `app.data` 1.000 (30 of 30), `:auto` 0.976 (83 of
85), `:core` 0.846 (44 of 52), `platform.map` 0.842 (32 of 38). The blob floor therefore bites three rows
today; the flat floor bites none — it is the second half of the axis, set one measurement above the worst row so
a namespace that keeps dissolving (the next `:core`) trips it rather than being merely reported. Both figures
are recomputed by the row's own command, never carried here as truth.

Risk: a share is sensitive to a single widely-imported helper; a row can be pushed over the blob floor by the
one file everything imports. Accepted: the issue names the row and the largest component's member count, so
the reader splits the helper's package or the row, and both are honest answers.

## D3 — The check's two rules, and why the baseline ratchet

- **A hard ceiling with hand-kept exemptions in the check's source.** Rejected: the exemptions then live in
  Kotlin, are invisible to a reader of the declaration table, and never go stale.
- **No rule; the report prints the extent.** Rejected: a printed figure that cannot be red is a reporter, and
  `guidelines/Structure.md` §6 says why a reporter inside a green gate reads as a rule.
- **Chosen: the ceiling is a rule, and `architecture/baseline.tsv` carries one row-subject entry per granted
  row.** `Baseline.kt` already refuses a file-subject exemption that no longer matches; this change adds the
  row subject — `(module, package)` — and the same staleness refusal: an entry whose row measures at or below
  the ceiling is `stale`, and a stale entry fails the check naming the entry and the row, so a grant cannot
  outlive the split it funded. Three entries are granted by this change (`app.platform.map` 38,
  `app.data` 30, `core.mapsource` 20) and each is named in the epic's body as the next generation's work;
  `:auto` and `:core` get none — the change splits them.
Second rule: **an interface is a port.** A row whose kind is `concept` or `feature` that declares a Kotlin
`interface` fails, naming the file. Eight files of `:core` declare one today
(`AutoClientProvider`, `AutoFavoritesProvider`, `AutoLocationProvider`, `AutoSearchHistoryProvider`,
`AutoSettingsProvider`, `CarSessionPresence`, `DrivingModeProvider`, `NavigationViewModel`), which is the
taxonomy statement `package-structure` already makes and never enforced. `platform` and `shell` rows are left
alone: a framework callback interface (a `CarAppService`, a `SensorEventListener`) is the framework's shape,
not a port this project owns.

Risk: the rule pushes an interface that is genuinely a value-type marker into `port` where it reads oddly.
Accepted: `port` is "a seam the delivery layer implements", and a marker interface implemented by a platform is
exactly that; a reviewer who disagrees can widen the rule by a later change with its own measurement.

## D4 — `:auto` becomes ten `shell` packages (option C)

Weighed in the epic: **(A)** move the renderer contract, host guards and session stack into `:core` ports first,
then declare `:auto`'s packages `platform/<name>` with the mirror rule applying; **(B)** relax
`platform`→`shell` imports inside one module; **(C)** split into `shell` packages now and promote later.

A is deferred, not rejected: `:auto` depends only on `:core`, so the renderer's contract, the surface host and
the session stack would have to move into `:core` before `:auto` could declare a single `platform` row that
passes `PLATFORM_IMPORTS_SIBLING_PLATFORM` — one design change ahead of any file moving, and `AutoMapRenderer*`
(7 files, ~4 500 loc) carries state types a port would have to enumerate. B is rejected: it weakens "a platform
imports nothing upward" for every module, and the seam it opens (`host`) becomes the next package that absorbs
whatever cannot be classified.

**Chosen: C.** Nine `shell` rows — `host`, `render`, `map`, `navigation`, `search`, `favourites`, `details`,
`addressbook`, `settings` (a tenth, `surface`, was added by the extent ceiling; see the amendment below) — each
holding one capability, with `RootScreen`, the session stack, the host guards,
`TemplateRefresh`, `CarListCapacityReader` and the observation seam in `host`. Nothing stays at
`com.naviveylin.auto`. A later change promotes the packages that need no sibling edge (`favourites`, `details`,
`addressbook`, `settings`, `search`) to `platform/<name>`, which is why the split's boundaries follow capability
rather than layer.

Risk: ten `shell` rows tell the reader less than one ladder does — a `shell` row may import anything, so the
gate cannot bite inside `:auto`. Accepted as a staging state with an exit: the promotion change is named in the
epic, and the extent and cohesion rows bite today.

**Amended 2026-12-07, by the measurement this design asked for.** The nine became ten: the split's own extent
figure put `auto.render` at 23 production files, over `DeclarationRules.ROW_EXTENT_CEILING` (15), so the drawing
kit left it for `auto.surface` (9) and the renderer's loop, gate, viewport and controller stayed (14). A row over
the ceiling is the monolith this change exists to remove, so it was split rather than granted an entry in
`architecture/baseline.tsv`; `guidelines/Structure.md` §1 carries the tenth row and its reason.

## D5 — `:core` leaves the `concept` blob, in six rows

`com.naviveylin.core` is declared `concept` and holds 52 files: providers, ViewModels, notification ids,
geometry, follow prediction, guidance and logging. Measured before the split (2026-12-07, the worktree): 39
same-package reference edges and only three 2-cycles (`NavigationState`↔`NavigationFailure`,
`DiagnosticsPlatform`↔`DiagnosticsLog`, `StringResolver`↔`ManoeuvreLabels`), so the package is nearly a DAG; no
file of it imports `android.*`/`androidx.*` or any other `com.naviveylin` package; and 18 edges cross the
clusters the first draft of this section proposed. That measurement is what fixes the kinds below — a `concept`
row imports nothing of ours, a `port` row imports `concept` only, a `feature` row imports `concept` and `port`
only, and a `concept` or `feature` row may not declare a Kotlin `interface` (D3) — so a cluster that reaches
another cluster's package cannot be `concept` unless the reached package is its own.

Two further measurements decide the rows:

- the nine symbols a `feature` row imports (`DiagnosticsLog`, `EngineTimeSource`, `FollowPrediction`,
  `Manoeuvre`, `ManoeuvreLabels`, `NavigationFailure`, `NavigationState`, `OverrunWindow`, `StringResolver`)
  must land in a `concept` or `port` row, or `feature`'s upward rule goes red in
  `com.naviveylin.feature.navigation` and `com.naviveylin.feature.map`;
- `core.platform` already holds 15 files, so the framework-bound kit needs its own `platform` row rather than a
  share of that one.

The six rows:

1. **`core.port`** (port, 12 files) — the eight interfaces (`AutoClientProvider`, `AutoFavoritesProvider`,
   `AutoLocationProvider`, `AutoSearchHistoryProvider`, `AutoSettingsProvider`, `CarSessionPresence`,
   `DrivingModeProvider`, and the interface inside `NavigationViewModel.kt`), the types they speak (`AutoPosition`
   with `AutoPositionUtil`, `AutoSettings`), and the pilot's own two files (`FavouritesStore`, `Resources`).
2. **`core.geometry`** (concept, 8) — `ProjectionUtils`, `VehicleAnchor`, `VehicleMarkerGeometry`,
   `OverrunWindow`, `FollowDisplayState`, `FollowPrediction`, `GeoDistance`, `GpsMarkerPalette`.
3. **`core.follow`** (concept, 6) — `FollowRefreshPolicy`, `SpeedStaleness`, `SpeedZoomTable`, `FixFreshness`,
   `ZoomAnimation`, `ZoomWalk`.
4. **`core.guidance`** (concept, 12) — `Manoeuvre`, `ManoeuvreTurnTypes`, `ManoeuvreLabels`, `RouteLength`,
   `RouteRows`, `RouteStepGuidance`, `NavigationState`, `NavigationFailure`, `NavigationFailureMapping`,
   `CoordinateFormat`, `DistanceFormat`, `StringResolver`.
5. **`core.diagnostics`** (concept, 4) — `DiagnosticsLog`, `DiagnosticsPlatform`, `LogLineCoordinates`,
   `EngineTimeSource`: the log sink, its platform shape, the coordinate rule and the engine clock. The kind is
   `concept` and not `platform` because a `feature` row imports two of the four and a `feature` may import
   `concept` and `port` only; `DiagnosticsPlatform` is a `fun interface`, which D3's rule does not read as a
   port.
6. **`core.runtime`** (platform, 12) — `EngineDispatchers`, `NotificationIds`, `NativeTileDataCache`,
   `MapStyleLoadReporter`, `ShortLinkResolver`, `BasemapReloadNotifier`, `StartMapSelection`, `BundledMapStyles`,
   `CarMapViewportProvider`, `FreeDrivingStatusProvider`, `RenderBufferPool`, `GroupOrdering`: the framework-bound
   kit and the state holders that read the ports. No `feature` row imports any of the twelve (measured), so
   `platform` is available for them.

Alternative 1: keep five rows and declare `geometry`, `follow` and `guidance` `platform` — rejected: the three
would claim a framework binding they do not have, and none of their files imports `android.*` (measured).
Alternative 2: refactor the 18 cross-cluster edges away so that each cluster closes and stays `concept` —
rejected for this change: it moves declarations between files, which is a design decision per cluster, and it
drops the "imports are rewritten, no other edit" property every slice's verification rests on. Both alternatives
are named in the epic's body as the next generation's work.

Risk: a file that belongs to two of the six is moved twice in two slices. Accepted: the slices are ordered so
the later one owns the contested name, and the extent row's figure is quoted after each.

## D6 — What stays unproven

- **No cohesion gate.** Konsist reads declarations and imports; a component share needs an edge graph the check
  would have to build from same-package references, and `StructureReport` prints figures for a reader, not a
  verdict. Cohesion is the sensor's row (`package-cohesion`), and `guidelines/Structure.md` §6 gains the
  sentence that says so, so the next author does not read a green gate as cohesion.
- **No bytecode, no runtime.** Every rule here reads sources. A package that is one blob through reflection
  reads as clean.
- Threading and lifecycle: unchanged. Every task moves declarations, files and imports; no code line changes
  meaning, and the renderer's thread discipline (`guidelines/MapCar.md` §14) is untouched by the move.

## Open decisions

none