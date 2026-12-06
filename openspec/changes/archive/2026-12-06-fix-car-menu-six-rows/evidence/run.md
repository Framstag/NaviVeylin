# Run — #1111 the car map menu carries six rows

## Result

Green. The starred row leaves the car map menu (seven rows → six, one per destination the menu opens) and
becomes the first row of the all-favourites group level's ordered sequence, inside the partitioning
`FavoritesScreenMapper.page` already performs at the host's capacity.

## Commands and outcomes

- `:auto:compileDebugKotlin :auto:compileDebugUnitTestKotlin` → BUILD SUCCESSFUL (39 s, no output).
- Targeted `MapTemplateFactoryTest` + `FavoritesScreenTest` → BUILD SUCCESSFUL in 36 s (54 cases).
- `:auto:testDebugUnitTest -PjvmTestsOnly --no-build-cache` → BUILD SUCCESSFUL in 1m 29s.
- `:architecture:test -PforceTests --no-build-cache` → BUILD SUCCESSFUL in 8s (structure untouched).
- `openspec validate fix-car-menu-six-rows --strict` → valid, after the `auto-favorites` requirement body
  was shortened below the validator's 500-character bound (the detail moved into the new scenario).
- `openspec archive fix-car-menu-six-rows` → `auto-favorites: ~1`, `auto-map-layout: ~1`;
  `openspec validate --specs` → 193 passed, 0 failed (two pre-existing long-requirement warnings stay in
  `auto-map-layout`, neither on the requirement this change moved).

## Falsification

Two mutations, each restored byte-for-byte (`falsification-restore.sha256` records the pre-mutation
hashes: `MapTemplateFactory.kt` `1d1c3d32…`, `FavoritesScreen.kt` `e2c0d4de…`), each green after the
restore.

1. The starred row re-added to `buildMenuContent` — `evidence/falsification-red-A.log`:

```
java.lang.AssertionError: expected:<6> but was:<7>
BUILD FAILED
```

2. The prepend dropped from `levelRows()` (`val starred = emptyList<LevelRow>()`) —
   `evidence/falsification-red-B.log`:

```
java.lang.AssertionError: expected:<[Starred favorites, Group1, Group2]> but was:<[Group1, Group2]>
java.lang.AssertionError: expected:<[Starred favorites, More (2)]> but was:<[Group1, More (1)]>
2 tests completed, 2 failed
BUILD FAILED
```

The third case (`noStarredEntryWhileNothingIsStarred`) holds under both trees by construction — it asserts
the absence of a row, which the retired tree also gave — so it is stated as a guard and not as one of the
two mutations' targets.

## What this leaves

- #1112 (`fix-car-menu-row-capacity`) now has a six-entry constant menu to partition; either order of the
  two items lands, as its item states.
- No structure row, no baseline entry and no file moved: the architecture ratchet is untouched
  (`rows=43 files=891 exemptions=0 rules=10`).
- `FEATURES.md` is not regenerated: its prose for `auto-map-layout#Content box acts as the app menu` names
  no menu row, so this change does not move it; the catalogue is generated per release by
  `.pi/skills/feature-list`.