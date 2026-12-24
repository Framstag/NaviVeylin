# Proposal — a phone search result row shows its type artwork in its own colours

- LOOP-ROUTE: guidelines/UIPhone.md §6a

## Why

**Observed.** On the phone and tablet search surfaces every result row led with the same solid
dark-blue square instead of the object type's stylesheet artwork, although the map in the same
session drew those POI symbols correctly (`store/phone/02-search.jpg`, `store/tablet-7/02-search.jpg`,
`store/phone/01-map.jpg`).

**Root cause.** `app/src/main/java/com/naviveylin/platform/map/SearchDialog.kt:806` passed the
leading-slot bitmap — the type artwork composed with the row's marking — through
`ColorFilter.tint(MaterialTheme.colorScheme.primary)`. A tint replaces every opaque pixel's colour
with the primary colour, so multi-colour artwork became one flat dark-blue square. The conversion
in `core/src/main/java/com/naviveylin/core/platform/SearchRowIcons.kt:83-85` and the bridge's
`renderTypeIcon` already preserve the stylesheet colours (the probe log records multi-colour
buffers, and the new core conversion case asserts two colours survive).

**Red case.** `SearchResultRowArtworkRasterTest.the row's leading slot keeps the type artwork's own
colours` fails on base with `expected red artwork pixels, got red=0 green=0` — XML
`tests="1" failures="1"` (`2026-12-24T16:20:45.612Z`),
`evidence/TEST-SearchResultRowArtworkRasterTest.red-on-head.xml`.

**Owning capability and guideline.** `openspec/specs/location-search/spec.md` owns the result row's
artwork rule; `guidelines/UIPhone.md` §6a "Phone search surface (unified search dialog)" stated
that the icon and marking were tinted with the primary colour, and now states that only the marking
is tinted while the type artwork keeps the stylesheet's colours.

surface: 2 production files, 2 cases added, 1 guideline rule — `tools/look.sh 'ColorFilter.tint' --path app/src/main/java/com/naviveylin/platform/map`

## What changes

- `app/src/main/java/com/naviveylin/platform/map/SearchDialog.kt` — the row asks
  `ResultMarkings.bitmapFor(marking, typeIcon, markingColor)` for the leading slot with the
  primary colour for the marking, and drops the `Image` colour filter so the artwork keeps its
  pixels.
- `core/src/main/java/com/naviveylin/core/platform/ResultMarkings.kt` — marking bitmaps can be
  drawn and cached in a requested colour; the marking is drawn in that colour alongside an
  untinted type icon, and the default remains white for the car host.
- `guidelines/UIPhone.md` §6a — the row's artwork rule says only the marking is tinted with the
  primary colour; the type artwork keeps the stylesheet's own colours.
- Cases: `SearchResultRowArtworkRasterTest` (phone row pixels) and the core
  `SearchRowIconsTest` conversion guard.

## Out of scope

The car's row reads the same cache through `peek` and applies no phone tint; no native bridge or
stylesheet change is needed because the artwork buffer already carries multiple colours.
