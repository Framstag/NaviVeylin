# Evidence — tasks 3.1–3.3/4.2–4.3: the bridge publishes the requested target (2026-12-23)

Both native entry points, one helper (`libosmscout-client-java/src/route_target.h`): the routed
geometry is transformed once inside the calculation job, its last vertex is the snapped target node,
and when the requested target lies beyond the snap tolerance:

- the description's last node takes the requested position (`RouteStateAgent`'s navigation target,
  the last step's position and the arrival/reroute/turn-around rules read it);
- the last node's cumulative distance carries the approach (`RouteTargetNodeDistanceMeters`, earlier
  nodes unchanged), so the description total and the last step's leg distance include it;
- the published polyline gains the requested position as its last vertex after
  `TransformRouteDataToPoints`, so the final segment is the approach and `polylineMeters` includes
  it.

The decision uses the routed polyline's last vertex (the snapped target node), not the description's
last node's location: `RoutePostprocessor::DistanceAndTimePostprocessor` places a node from its own
path entry's current node, and the final target entry has no path object, so that location is the
node before the routed end. Using it made an on-network target (a point on a road) look 175 m off
and append a duplicate last vertex; the device case `targetOnNetworkIsPublishedUnchanged` caught
that and now passes with `final segment 176 m`.

## After (emulator-5554, same NRW map, same coordinates)

```
$ adb shell run-as com.framstag.naviveylin ls files/maps
basemap
europe-germany-nordrhein-westfalen
search_history.json
settings.json
viewport-andorra.json
viewport-europe-germany-nordrhein-westfalen.json

$ adb install -r -t app/build/outputs/apk/mobile/debug/app-mobile-debug.apk
$ adb install -r -t app/build/outputs/apk/androidTest/mobile/debug/app-mobile-debug-androidTest.apk
$ adb shell am instrument -w -e class com.naviveylin.route.RouteTargetPositionDeviceTest \
    com.framstag.naviveylin.test/androidx.test.runner.AndroidJUnitRunner
OK (3 tests)
```

Logcat numbers from the same run:

```
RouteTargetPosition: requested target vs published last point 0 m, vs last step 0 m,
                     final segment 118 m, total 11466 m
RouteTargetPosition: on-network target: published last point 0 m from the request,
                     final segment 176 m
RouteTargetPosition: lengths: total 11466 m, step legs 11466 m, drawn polyline 11625 m,
                     approach 118 m, last step from start 11466 m, last leg 118 m
```

The class XML is `evidence/TEST-com.naviveylin.route.RouteTargetPositionDeviceTest.xml`
(`tests="3" failures="0"`, timestamp `2026-12-23T14:10:30`); the raw instrumentation output is
`evidence/green-after-fix-target.log`. The bridge logs the approach in metres only (no coordinate):
`Route target: the requested target lies 118 m from the snapped node (tolerance 1 m), so the approach
is published as the last segment`.

## 3.3 / 4.3 — guideline, docs and build

```
$ ./tools/check-doc-routes.sh
check-doc-routes: all 365 section references resolve, all 8 skill references resolve
$ ./tools/check-rule-routes.sh
check-rule-routes: every glob matches the tree and all 698 named rule(s) are reached
$ ./gradlew :app:assembleMobileDebug :app:assembleMobileDebugAndroidTest
BUILD SUCCESSFUL in 1m 24s
$ ./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.ui.route.*"
BUILD SUCCESSFUL in 1m 36s (231 tests, 0 skipped, 0 failures, 0 errors in the route suite XMLs)
```

`guidelines/DesignNative.md` §5a gained the endpoint publication bullet; the routing rows in
`AGENTS.md` quote §5a's measured 8.6 kB after the edit. No JNI signature changed and no Kotlin
production code changed; `app/src/main/cpp/libosmscout/Tests/meson.build` registers `RouteTargetTest`.
