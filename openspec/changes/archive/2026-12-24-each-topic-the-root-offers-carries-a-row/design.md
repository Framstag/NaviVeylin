# Design

## Context

See `proposal.md` — Why. The surface renders entirely from `SettingsRegistry.root`
(`ui/settings/SettingsRegistry.kt`), one `SettingsTopicTable` per topic file under
`ui/settings/specs/`; `SettingsTopicPage` filters by `SettingSpec.enabled` and groups by `section`, and
has no empty state, so a zero-row table is a title bar over an empty column. `SettingsTopic` is an enum
whose declaration order *is* the root order, and `SettingsRegistryTest` and `SettingsSurfaceTest` both
read it.

Constraints: `architecture/structure.tsv` lets `com.naviveylin.ui.settings` import `concept` and `port`
only, so the surface cannot reach the Map Manager's screen (a `platform/mapmanager` row) and must not —
which the removed link rows had turned into a `() -> Unit` callback threaded from both hosts. The
OpenSpec validator requires a `MODIFIED` block to repeat every shipped scenario and refuses a `MODIFIED`
requirement that drops one, so a requirement whose scenarios are removed is removed whole and its
replacement added.

## Goals / Non-Goals

Goals: the root offers only topics that own a row; the rendering row lives where its subject says; the
blank page and the pointer topic cannot come back without a red case.

Non-goals: moving the Map Manager into the surface (a 779-line screen with its own ViewModel, refused by
the user), any new persisted setting, the car's grouped preferences, the wide two-pane layout (#726).

## Decisions

### D1 — The two pointer topics are removed, not kept as links and not populated

| option | what it costs | why rejected |
|---|---|---|
| A. keep the six topics, give each pointer topic a link row | one row each, one spec requirement, two cases | the user's instruction; and a page that edits nothing is a page the user leaves again |
| B. move the Map Manager's body into the surfacce's Karte & Daten page | a 779-line screen and two ViewModels inside a modal overlay, a scroll nesting problem (`LazyColumn` inside a `verticalScroll` column), and a seam for a package the structure rule forbids the surface to import | refused by the owner: the Map Manager stays separate |
| C. remove both entries and the link-row control kind | `SettingsTopic` loses two constants, `SettingControl.LINK` and its payload go, both hosts lose two parameters | — chosen |

Consequence accepted: the map menu is the one path to both surfaces. It already carried "Download Maps"
and "About", so no entry point is lost and no route changes.

### D2 — Render mode moves to Erweitert

Alternatives: keep it in Karte and retire Erweitert (a shipped requirement is rewritten for nothing);
leave Erweitert empty (the defect); move it (chosen). Rationale: the taxonomy's placement rule is "the
topic that owns its subject", and render mode's subject is the cost model of drawing a frame — `TILES`
serves a cached bitmap, `DIRECT` redraws every frame (`guidelines/MapRendering.md` §1b) — not what the
map looks like. The row keeps its key, scope, choices, label and help line, so no stored document and no
car consumer is affected.

### D3 — The guard lives in `SettingsRegistryTest`, over the tables

Alternatives: assert non-emptiness in each topic's own test (the shape that failed — nobody wrote one for
the blank three); assert it on the rendered page (a Compose page per topic, failing for a rendering
reason when the table is the cause); one loop over `SettingsRegistry.root` (chosen). The failure message
names the offending topic, which is what a reader needs.

### D4 — The Erweitert page reuses `settings_section_map_presentation`

The renderer always prints a section title above a topic's rows. Reusing the existing title ("Presentation"
/ "Darstellung") is accurate for a rendering row, costs no string, and keeps this change out of the
resource files apart from the two deletions. Alternatives — a section named after the topic, or after the
row — repeat the page title or the row label.

### D5 — `SettingSpec.write` becomes non-null

The link rows were the only rows with no write. With them gone, a nullable write is a branch no row
reaches and a row kind that edits nothing, so the field is a plain transform and the surface's null guard
and the host's null check go with it. Alternative: keep it nullable for a future link row — but the
requirement that made such a row legal is removed, so the type states what the surface can now show.

### D6 — No taxonomy rule for subject-less rows

A future row that fits no subject topic has no stated home beyond "Erweitert holds rows no subject
claims", which the topic's own comment states. Encoding that as a requirement would make Erweitert the
default destination for exactly the rows nobody decided about. Recorded as a trade-off rather than
encoded as a rule.

## Open decisions

none

## Risks / Trade-offs

- [A test that reads a table by topic stops covering a moved row] → the render-mode assertions move to
  `AdvancedTopicTest` in the same task, and `SettingsRegistryTest#everySheetDroppedSettingHasARowAndAPage`
  stays keyed on the key, so a row that loses its home entirely is still caught.
- [The car's projection loses a row when a row changes topic] → `render-mode` is `SHARED` and the car's
  rows come from `SettingsRegistry.rowsFor`, not from the topic table; `AdvancedTopicTest` asserts the car
  still receives it, and `MapTopicTest` no longer lists it.
- [A `MODIFIED` block silently drops a scenario at archive] → the delta removes the link requirement
  whole and repeats all four remaining shipped scenarios verbatim; `openspec validate --strict` is run
  before the artifact is called finished.
- [The file census in `StructureReportTest` pins a count] → the new `AdvancedTopicTest.kt` moves it, and
  the figure is re-taken from the run rather than guessed.

## Migration Plan

Single commit series; no data migration. `AppSettings` is untouched, so a settings document written
before the change decodes to the same values, and a revert restores the six-topic root without a schema
change.

## Verification

- Unit, mobile and automotive debug variants: `SettingsRegistryTest#everyTopicTheRootOffersHoldsARow`,
  `#theRootHoldsFourTopicsInOrder`, `SettingsSurfaceTest#theRootShowsFourTopicsAndNoSettingRow`,
  `SettingsSurfaceRowsTest#theKartePageRendersEveryRowItDeclares`,
  `#theAdvancedPageRendersItsRow`, `AdvancedTopicTest` (4 cases), `MapTopicTest`.
- Revert-checks, one mutation each: empty `advancedTopicRows` and the guard must fail naming `ADVANCED`;
  put the rendering row back on the Karte table and both page cases must fail; restore, forced green.
- On device: the root lists four topics, Erweitert shows the rendering row with both choices and a pick
  survives a restart, the map menu still opens the Map Manager and the About dialog.
- `tools/check-doc-routes.sh` and `tools/check-change-readiness.sh` stay green.
