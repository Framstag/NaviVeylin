<!-- reconstructed: 2026-12-18 from issue #1326, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A phone search result row draws a flat blue square where its type's artwork belongs

## Why

- **Observed** ✗: on `emulator-5580` (Pixel_8, 1080x1920, en-US) a query of `Deutsches Bergbau-Museum` draws rows for `tourism_museum_building`, `railway_station` and `tourism_information`, and all three lead with the same solid dark-blue square instead of their type's artwork. Same on the tablet slot at 1440x2560.
- **Evidence** ⊨: `store/phone/02-search.jpg` and `store/tablet-7/02-search.jpg` (committed with `store-assets`, f35ae256); the map drawn in the same session shows its POI symbols correctly (`store/phone/01-map.jpg`), so the artwork exists and the row path is what differs. The shipped case cannot see it: `SearchResultRowComposeTest`'s `the type icon is drawn in the leading slot` feeds a **blank** 
- **Scope** ℹ: the phone search surface. The car's own row (`auto/…/search/SearchScreen.kt`) reads the same cache through `peek` and was not observed to carry an icon at all, so a fix in the cache reaches both and a fix in the phone row reaches one — the change states which.
- **Ready change** ℹ: `openspec/changes/a-result-row-shows-its-type-artwork` (`LOOP-CHANGE-READY: ok`, `openspec validate … --strict` valid): two new cases (a Compose case that asserts pixels rather than presence, a core case on the conversion), the fix at the measured layer, and one sentence in `guidelines/UIPhone.md` §6a.
<!-- fingerprint: 59f288b90bbef91a1bf734733ce086b34eb6dffeaf55273df1c132b4c089bced -->
<!-- tier: b -->
<!-- change: a-result-row-shows-its-type-artwork -->

<!-- prio: band=p2 score=8 sev=3 reach=2 conf=2 occ=1 basis=423434d22e842e3788209c4e9ae8a3a97457732783c469bd24ab9e262fbcd86d at=2026-12-17 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1326 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-result-row-shows-its-type-artwork`.
