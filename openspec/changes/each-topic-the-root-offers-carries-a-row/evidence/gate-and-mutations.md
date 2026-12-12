# Evidence — each topic the root offers carries a row

## 1. The two mutations (the guard and the move are falsifiable)

One mutation at a time, the file restored from the commit (`git checkout --`) before the next.

```
guard:  advancedTopicRows := emptyList()
        ./gradlew :app:testMobileDebugUnitTest --tests "...SettingsRegistryTest" -PforceTests --no-build-cache
        6 tests completed, 2 failed
        everyTopicTheRootOffersHoldsARow FAILED
          every topic the root offers holds at least one row; these open an empty page: [ADVANCED]
        everySheetDroppedSettingHasARowAndAPage FAILED   (render-mode lost its home)
        restored: git checkout -- AdvancedTopic.kt

move:   render-mode back in mapTopicRows, advancedTopicRows := emptyList()
        git show HEAD~1:.../MapTopic.kt, HEAD~1:.../AdvancedTopic.kt
        24 tests completed, 6 failed
        SettingsSurfaceRowsTest > theKartePageRendersEveryRowItDeclares FAILED
        SettingsSurfaceRowsTest > theAdvancedPageRendersItsRow FAILED
        AdvancedTopicTest > theTopicHoldsOnlyTheRenderingRow FAILED
        AdvancedTopicTest > theRenderingRowOffersBothValuesAndRoundTrips FAILED
        AdvancedTopicTest > theRenderingRowIsAChoiceNotACycle FAILED
        AdvancedTopicTest > anUnknownStoredValueFallsBackToTheDefault FAILED
        restored: git checkout -- MapTopic.kt AdvancedTopic.kt, forced green
```

A red-on-HEAD run of the guard was taken when the case was first written (3 failures naming
`MAPS_AND_DATA, ADVANCED, ABOUT`), but that run's XML and the case itself were removed by a concurrent
loop run's `git clean` before they could be committed; the mutation above is the record that survives.

## 2. The gate

```
$ ./gradlew test -PforceTests --no-build-cache
BUILD SUCCESSFUL in 14m 37s

app/build/test-results/testMobileDebugUnitTest          tests=2346 failures=0
app/build/test-results/testAutomotiveDebugUnitTest      tests=2346 failures=0
core/build/test-results/testDebugUnitTest               tests=684  failures=0
auto/build/test-results/testDebugUnitTest               tests=1021 failures=0
osmscout-client-java/build/test-results/test            tests=115  failures=0
architecture/build/test-results/test                    tests=48   failures=0
                                                       6560 tests, 0 failures
```

`StructureReportTest#greenRunPrintsFigures` pins the source-file census; the new `AdvancedTopicTest.kt`
moves it, and the figure was re-taken from the failing run (922 on the old base -> the tree's own 921)
rather than guessed.

`GermanTranslationCompletenessTest` caught the one real slip of this change: the German file lost
`settings_topic_maps_data` and `settings_topic_about` with the topics while the English file kept them.
Both are gone from both locales now.

## 3. Device (Pixel AVD, SDK 37, `emulator-5580`)

```
installed with adb install -r -t app-mobile-debug.apk, force-stop + am start, 28 s settle
map screen -> "Menu" [53,149][116,212] -> menu holds Settings, Download Maps, About, Favorites, Search

"Settings" [148,679][284,732]
  root shows exactly: Karte, Navigation & Route, Hinweise & Sprache, Erweitert
  NO "Karten & Daten" entry, NO "Über NaviVeylin" entry

"Erweitert" [42,748][975,811]
  page shows: title "Erweitert", section "Presentation", row "Rendering",
              help "Draws the map from cached tiles or directly every frame.
                    Android Auto reads the same value.",
              options "Tile cache" and "Direct"
  the checked option at [42,562][1038,688] is "Direct" — the value picked on this AVD before the
  restart of the app, so the pick outlived the process
  screenshot: .pi/logs/device-check2/advanced.png (58 992 bytes)

menu -> "About" [148,805][247,858]
  the About dialog opens exactly as before: description, "Copyright 2026", source URL,
  OSM attribution, "Open source licenses", "Diagnostics", privacy paragraph, Close
```

Not observed on this build, and why: the menu's "Download Maps" entry and a *fresh* rendering pick,
because this AVD began raising `NaviVeylin isn't responding` / `System UI isn't responding` after the
first restart and then served no new screen. The Map Manager route is untouched code (the menu entry and
its `NavGraph` destination are unchanged), and the same destination was opened on the earlier AVD in this
session through the row this change removes.
