# Tasks — each topic the root offers carries a row

- [x] 1.1 Remove `SettingsTopic.MAPS_AND_DATA` and `SettingsTopic.ABOUT`, the two tables, the
      `SettingControl.LINK` / `SettingControlPayload.Open` / `SettingsLinkTarget` declarations, the
      surface's link branch and the two host parameters; verify the module compiles and no reference to
      the removed names remains (spec: `settings-taxonomy` — "The settings root holds four topics"; spec:
      `settings-surface` — "A link row leaves the surface" removed).
- [x] 1.2 Move the `render-mode` row (with its choices and `renderModeOf`) from `MapTopic.kt` to
      `AdvancedTopic.kt`, keeping key, scope, label, help line and choices; the Erweitert section reuses
      `settings_section_map_presentation`; verify `AdvancedTopicTest` and `SettingsSurfaceRowsTest`
      (`#theAdvancedPageRendersItsRow`, `#theKartePageRendersEveryRowItDeclares`) pass (spec:
      `settings-surface` — "Erweitert carries the rendering trade-off").
- [x] 1.3 Make `SettingSpec.write` non-null and drop the surface's and the host's null guards; verify the
      module compiles and every row still declares a write (design D5).
- [x] 1.4 Add `SettingsRegistryTest#everyTopicTheRootOffersHoldsARow` and rename the root-order case to
      `#theRootHoldsFourTopicsInOrder`; verify both are green (spec: `settings-surface` — "Every topic the
      root offers opens onto a row"; spec: `settings-taxonomy` — "A topic that would hold no row is not
      offered").
- [x] 1.5 Remove `settings_topic_maps_data` and `settings_topic_about` from both locales and correct the
      comments that counted six topics; verify `GermanTranslationCompletenessTest` is green (the case that
      caught the English file keeping the two names).
- [x] 1.6 Revert-check the guard: empty `advancedTopicRows` once, confirm
      `SettingsRegistryTest#everyTopicTheRootOffersHoldsARow` fails quoting `[ADVANCED]`, restore, forced
      green.
- [x] 1.7 Revert-check the move: put the rendering row back on `mapTopicRows` and empty
      `advancedTopicRows`, confirm `SettingsSurfaceRowsTest#theKartePageRendersEveryRowItDeclares`,
      `#theAdvancedPageRendersItsRow` and the four `AdvancedTopicTest` cases fail; restore, forced green.
- [x] 1.8 Update `guidelines/UIPhone.md` section 20 (four topics, the pointer-topic rule, the Erweitert rule) and
      `guidelines/UIPhoneMap.md` section 7 ("four topics"); verify `tools/check-doc-routes.sh` reports no
      unpriced or mispriced row.
- [x] 1.9 Run the gate over the whole tree in both flavors; verify green and record the tallies
      (`guidelines/BuildGate.md` §2a, `BuildEvidence.md` §4a).
- [x] 1.10 On device in portrait: the root lists four topics, Erweitert draws the rendering row with both
      choices, a pick persists across a restart, and the map menu still reaches the Map Manager and the
      About dialog (`guidelines/BuildNative.md` section 10g).

## Workflow follow-up

- Archive the change once the device step is taken and the reviewer round the loop requires has happened.
- The change directory was wiped once by a concurrent loop run's `clean` while it was untracked; the
  artifacts are committed now so a later run cannot take them again.
