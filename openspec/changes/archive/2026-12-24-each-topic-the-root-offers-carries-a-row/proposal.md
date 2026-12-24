# Proposal

## Why

The settings root offered six topics and two of them were doors, not settings: "Karten & Daten" held a
row that only opened the Map Manager screen, "Über NaviVeylin" one that only opened the About dialog.
Neither topic owned a stored value, so both pages rendered a title bar over nothing to set, and the
link-row control kind existed only to carry those two pointers. A third topic, "Erweitert", was empty
for a second reason: the rows it was meant to hold went to "Karte" in the foundations change, and the
tile-cache controls are runtime constants rather than settings.

Nothing could fail: `SettingsRegistryTest` asserted the topic list and a key's uniqueness, never that a
topic has a row, and the link cases passed a synthetic table to the surface instead of reading the
registry. The map menu already carries "Download Maps" and "About", so both doors had a real home.

## What Changes

- The topics `MAPS_AND_DATA` and `ABOUT` are removed from `SettingsTopic`, `SettingsRegistry.root` and
  the surface, together with `SettingControl.LINK`, `SettingsLinkTarget`, `SettingControlPayload.Open`,
  the surface's link branch and the `onOpenMapManager` / `onOpenAbout` parameters both hosts passed.
  The Map Manager stays its own screen and the About dialog its own surface, reached from the map menu.
- The `render-mode` row moves from the Karte topic to the Erweitert topic. It keeps its key,
  `SettingScope.SHARED`, its choices, its label and its help line; only `topic` and `section` change.
- `SettingSpec.write` becomes non-null: no row edits nothing.
- A registry case asserts every topic the root offers holds at least one row.
- The root becomes Karte, Navigation & Route, Hinweise & Sprache, Erweitert.
- Additive for the user's data, breaking for the surface's contract: no stored setting, key or
  settings-file field changes, and the rollback is a revert of this change's files.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `settings-taxonomy`: "The settings root holds six topics and no deeper level" is removed and replaced
  by a four-topic requirement, plus an added requirement that a topic is only offered when it holds a
  row.
- `settings-surface`: the requirement "A link row leaves the surface" is removed (no link row exists);
  "Every persisted phone setting is editable from the surface" loses render mode from its Karte
  scenario and gains one for Erweitert; "Every topic the root offers opens onto a row" is added.

## Impact

`app/src/main/java/com/naviveylin/ui/settings/` (`SettingSpec.kt`, `SettingsTopic.kt`,
`SettingsRegistry.kt`, `SettingsSurface.kt`, `specs/MapTopic.kt`, `specs/AdvancedTopic.kt`), its two
hosts (`ui/MainScreen.kt`, `platform/map/MapCanvasScreenModalBands.kt`), `values/strings.xml` and
`values-de/strings.xml`, the settings test package, `architecture/.../StructureReportTest.kt` (the file
census) and `guidelines/UIPhone.md` section 20 and `UIPhoneMap.md` section 7.

LOOP-ROUTE: guidelines/UIPhone.md §20

Not in scope: the car's grouped preferences (`PreferencesScreen` still reads its own list), the wide
two-pane layout (#726), and any new advanced setting.

surface: 4 cases added (registry guard, advanced page, and the two cases the car assertion and page
absence live in), 2 link cases removed with their requirement, 2 rows removed (both were link rows),
1 row moved between topics, 2 requirements removed, 1 requirement renamed, 2 requirements added, 0
stored settings changed, 2 topic strings removed per locale — command:
`grep -c 'SettingsTopicTable(' app/src/main/java/com/naviveylin/ui/settings/SettingsRegistry.kt`
(6 on HEAD, 4 after); `grep -c 'render-mode'
app/src/main/java/com/naviveylin/ui/settings/specs/MapTopic.kt
app/src/main/java/com/naviveylin/ui/settings/specs/AdvancedTopic.kt` (1 and 0 on HEAD, 0 and 1 after).
