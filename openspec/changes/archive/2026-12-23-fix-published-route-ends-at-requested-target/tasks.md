# Tasks

## 1. Record the contract first (measure on HEAD)

- [x] 1.1 Create `app/src/androidTest/java/com/naviveylin/route/RouteTargetPositionDeviceTest.kt` with an
  NRW candidate pair (start on the routable network, target deliberately off the network) and cases
  `publishedTargetIsTheRequestedTargetPosition` (last polyline point and last step position are the
  requested target within 1 m; penultimate point is the routed last vertex; final segment exceeds the
  tolerance), `targetOnNetworkIsPublishedUnchanged` (a target equal to a prior route's last vertex adds no
  trailing point/zero-length segment) and `snappedTargetKeepsOneRouteLength` (total, sum of step legs and
  drawn polyline all include the approach and agree within 2 %). Run it on the phone emulator against
  HEAD with the installed NRW map (`am instrument`, never `connectedAndroidTest`), copy the JUnit XML into
  the change's `evidence/` and the item directory, and record the red-on-HEAD case name, XML
  `tests=`/`failures=` and timestamp. Verify: the case fails on HEAD because the published end is the
  snapped node (spec `osmscout-jni` — An off-network target is published as the requested position; A
  snapped target does not split one route into two lengths; design D1/D3).
- [x] 1.2 Record the same JUnit XML tally and case name in this change's `proposal.md` Why and in
  `evidence/red-on-head-target.md`, with `run-as com.framstag.naviveylin ls files/maps` quoted from the
  same run. Verify: the XML is under `evidence/` and under the item's evidence directory, and the tally
  matches it (`tools/loop/evidence-check.sh <change> --root .`).

## 2. Native helper and its host tests

- [x] 2.1 Add `app/src/main/cpp/libosmscout/libosmscout-client-java/src/route_target.h`: a
  dependency-free header (no libosmscout includes, the shape of `route_start.h`) exposing the approach
  distance between the requested target and the snapped node, the named snap tolerance and the append
  decision, and the rule that offsets only the last node's cumulative distance by the approach. Verify:
  the header compiles alone in a translation unit with `-std=c++20 -fsyntax-only -Wall -Wextra -Wpedantic
  -Wconversion -Wshadow` clean, and the JNI fast compile is clean (spec `osmscout-jni` — An off-network
  target is published as the requested position; design D4/D5).
- [x] 2.2 Add `app/src/main/cpp/libosmscout/Tests/src/RouteTargetTest.cpp` and register it in
  `Tests/meson.build` beside `RouteStartTest`. Cases: identical points give a zero approach; a point
  inside the tolerance is not appended; a point beyond it is; a non-finite position yields zero; the
  offset leaves earlier nodes unchanged and adds exactly the approach to the last node. Verify:
  `meson test -C hostbuild "Check route target"` green with the new cases listed (spec `osmscout-jni`; design
  D3/D5).
- [x] 2.3 Revert-check the last-node-only offset rule (new invariant: earlier nodes are unchanged). Single
  mutation: make the offset add the approach to every node instead of only the last. The named case from
  2.2 (earlier nodes unchanged) must fail; restore the mutation, rebuild and re-run green. Record both
  runs in `evidence/revert-check-target-last-node.md` (spec `osmscout-jni` — A snapped target does not split
  one route into two lengths; design D3; `revert-check` skill).

## 3. Bridge wiring and guideline

- [x] 3.1 In `OSMScoutClient.cpp` `calculateRouteWithObjectsWithProfile` and
  `calculateRouteWithObjectsAsync`, after the postprocessors and the existing start block, transform the
  routed geometry once there and compute the target approach from its last vertex (the snapped target
  node; the description's last node's location is the node behind it) and `dest`; when
  `ShouldAppendRouteTarget(approach)` is true, set the last node's location to `dest`, offset its
  cumulative distance with `RouteTargetNodeDistanceMeters`, record the approach metres, and log the
  approach in metres only (no coordinate). Verify: JNI compile clean; the description's last node (and
  therefore the last step position the step collector produces) is the requested target (spec
  `osmscout-jni` — An off-network target is published as the requested position; design D1/D2/D3).
- [x] 3.2 Append the requested target as the last published polyline point in both pipeline fills
  (`latitudes`/`longitudes`, count = routed points + prepend start + append target), so the polyline,
  `totalDistance` (last step cumulative distance) and `polylineMeters` include the target approach once.
  Verify: the device cases from 1.1 flip green in 4.2, including `targetOnNetworkIsPublishedUnchanged`
  with no trailing vertex when the approach is within tolerance (spec `osmscout-jni` — A snapped target
  does not split one route into two lengths; design D1/D3/D5).
- [x] 3.3 Update `guidelines/DesignNative.md` §5a with the endpoint publication rule: a calculated route
  publishes both requested endpoints (start and target) when snapped, and the approach enters the route's
  length but not its routed time; the description's last node is the navigation target. Verify:
  `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass (guideline edit owed by
  `LOOP-ROUTE: guidelines/DesignNative.md §5a`).

## 4. Verification

- [x] 4.1 Run the host helper case and the libosmscout host suite affected by the header:
  `meson test -C hostbuild "Check route target" --timeout-multiplier 2 --print-errorlogs`. Verify: green
  with the new cases listed. (spec `osmscout-jni`; design Verification).
- [x] 4.2 Build and install the mobile debug app + androidTest APK on the emulator with `adb install -r -t`
  (never uninstall/clear; existing NRW map data kept), confirm
  `run-as com.framstag.naviveylin ls files/maps` lists a routable region, run
  `RouteTargetPositionDeviceTest` with `am instrument -w -e class ...`, and read the JUnit XML. Verify:
  all three cases green; copy the XML into `evidence/` and the item directory, and record the tally with
  the maps listing in `evidence/green-after-fix-target.md`. (spec `osmscout-jni`; design D2/D3).
- [x] 4.3 Build verification: `./gradlew :app:assembleMobileDebug :app:assembleMobileDebugAndroidTest`
  (native submodule build included) completes with `BUILD SUCCESSFUL`, and the focused unit tests the
  delta reaches stay green (the route-analysis step anchor cases are untouched, no Kotlin production code
  changed). Verify: verdict line and exit status.
