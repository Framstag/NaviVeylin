# Evidence — task 1.1/1.2: the device contract on HEAD (2026-12-23)

The test class `app/src/androidTest/java/com/naviveylin/route/RouteTargetPositionDeviceTest.kt`
was added before any production code and run against the HEAD build on `emulator-5554`, with the
installed NRW region:

```
$ adb shell run-as com.framstag.naviveylin ls files/maps
basemap
europe-germany-nordrhein-westfalen
search_history.json
settings.json
viewport-andorra.json
viewport-europe-germany-nordrhein-westfalen.json
```

```
$ adb install -r -t app/build/outputs/apk/mobile/debug/app-mobile-debug.apk
$ adb install -r -t app/build/outputs/apk/androidTest/mobile/debug/app-mobile-debug-androidTest.apk
$ adb shell am instrument -w -e class com.naviveylin.route.RouteTargetPositionDeviceTest \
    com.framstag.naviveylin.test/androidx.test.runner.AndroidJUnitRunner
Tests run: 3,  Failures: 2

Error in snappedTargetKeepsOneRouteLength(com.naviveylin.route.RouteTargetPositionDeviceTest):
java.lang.AssertionError: the published total 11347 m exceeds the routed-only length 11347 m by 0 m, which must include the 118 m approach

Error in publishedTargetIsTheRequestedTargetPosition(com.naviveylin.route.RouteTargetPositionDeviceTest):
java.lang.AssertionError: the published polyline ends 118 m from the requested target (Fühlinger See, open water); it must end where the caller asked to go
```

The named red-on-HEAD case is `publishedTargetIsTheRequestedTargetPosition` (the published end is
still the snapped node 118 m from the requested target); the length case fails for the same missing
approach. The class XML is `evidence/TEST-com.naviveylin.route.RouteTargetPositionDeviceTest.xml`
(`tests="3" failures="2"`, timestamp `2026-12-23T14:01:00`); the raw instrumentation output is
`evidence/red-on-head-target.log`. The on-network case `targetOnNetworkIsPublishedUnchanged` passed
on HEAD, as it must keep doing.

Candidate pair: start `Köln, Neumarkt` (on the Cologne road network) → target `Fühlinger See, open
water` (deliberately off the network; the snapped route ends 118 m short of it).
