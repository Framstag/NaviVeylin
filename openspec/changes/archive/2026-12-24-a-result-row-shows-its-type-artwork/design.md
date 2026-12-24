# Design — a phone search result row shows its type artwork in its own colours

## Root cause

`SearchDialog.SearchResultItem` drew the leading slot with
`colorFilter = ColorFilter.tint(MaterialTheme.colorScheme.primary)`
(`app/src/main/java/com/naviveylin/platform/map/SearchDialog.kt:806` on base). A Compose colour
filter replaces every opaque pixel of the whole bitmap, so the stylesheet's multi-colour type
artwork arrived as the single dark-blue primary colour. The artwork source and the conversion are
not the fault: the bridge's `renderTypeIcon` returns multi-colour `0xAARRGGBB` words, and
`SearchRowIcons.resolve` builds an `ARGB_8888` bitmap through
`Bitmap.createBitmap(colors, sizePx, sizePx, Bitmap.Config.ARGB_8888)`.

## Single fix

`ResultMarkings` gains a marking-colour parameter: marking bitmaps are rendered and cached per
(marking, colour), and `bitmapFor(marking, typeIcon, markingColor)` composites a marking in that
colour beside the untouched type icon (the existing white default stays for the car host).
`SearchResultItem` passes `MaterialTheme.colorScheme.primary.toArgb()` as the marking colour and
removes the `Image` colour filter. The type artwork therefore keeps its own pixels while a
favorite/perfect marking is still the primary colour. `guidelines/UIPhone.md` §6a states the same
rule.

## Blast radius

`app/src/main/java/com/naviveylin/platform/map/SearchDialog.kt`,
`core/src/main/java/com/naviveylin/core/platform/ResultMarkings.kt`, `guidelines/UIPhone.md` §6a,
the two cases (`SearchResultRowArtworkRasterTest`, `SearchRowIconsTest`), the raster case's entry
fixture (`SearchResultRowFixtures.kt`), and this change's capability delta. No native, submodule,
JNI signature or schema change.

## Rollback

Revert the two production hunks and the guideline sentence; the new raster case and the core
conversion case go with them. The car row's white-marking path is unchanged.

## Alternatives eliminated

- **Tinting only the marking through the Compose `Image` filter** — `ColorFilter.tint` is applied
  to the whole bitmap, not per layer, so it cannot distinguish the composite's marking from its
  artwork.
- **Changing `SearchRowIcons` conversion** — the conversion already preserves multi-colour pixels;
  the new core case passes on base and fails only when the conversion is mutated.
- **Changing native `renderTypeIcon`** — the probe records several distinct colours per type; the
  flat square appears after the bitmap reaches the phone row.

## Open decisions

none
