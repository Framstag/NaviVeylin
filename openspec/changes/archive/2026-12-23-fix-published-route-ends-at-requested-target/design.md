# Design — fix-published-route-ends-at-requested-target

## Context

Facts the decisions depend on, each read in the tree at base `aaa7f9290`:

- The requested target is the caller's coordinate, already in hand where the router snaps it:
  `osmscout::GeoCoord dest(destLat, destLon)` (`OSMScoutClient.cpp:7253` and `:7796`), passed to
  `ResolveRoutePosition(routingService, osmscout::RouteEndpoint::Target, dest.GetLat(), dest.GetLon(), …)`
  (`:7419`–`:7423`; `:7830`-era twin in `calculateRouteWithObjectsAsync` at the second pipeline). Nothing
  after that call reads `dest`.
- The snapped target is what gets published: `TransformRouteDataToPoints` emits the route's geometry
  to the snapped target node as its last vertex, while the description's last node's location is the
  node before it (`RoutePostprocessor::DistanceAndTimePostprocessor` places each node from its own
  path entry's current node, and the final target entry has no path object, so it repeats the last
  location). The requested coordinate is discarded.
- The last instruction position is the description's last node location (`RouteStep.coord =
  node.GetLocation()`, `RouteStepCollector.cpp:254`).
- The navigation target is the description's last node location: `RouteStateAgent.cpp:69`
  (`Nodes().rbegin()->GetLocation()`); the 30 m arrival test is `RouteStateAgent.cpp:100`–`:101`
  (`distanceToTarget < Meters(30)`), and the reroute message targets the same `target`
  (`RouteStateAgent.cpp:87`–`:90`). The "turn around" guard after arrival is `NavigationEngineListener.kt`
  `handleRerouteRequest` (a reached destination is not re-acquired, spec `reroute-trigger`).
- The destination pin is drawn from the caller's own coordinate (`ui/route/RouteGeometry.kt:49`), while
  the adopted route's endpoints are the polyline's ends (`:26`).
- The start end already has the symmetric rule: `route_start.h` and the blocks at `OSMScoutClient.cpp:7520`–
  `:7554` and `:8105`–`:8139`, with polyline prepend at `:7650`–`:7671` and `:8238`–`:8259`.

## Decisions

### D1 — The bridge publishes the requested target (not the app, not the pin)

| Alternative | Consequence |
|---|---|
| **A (chosen)** `OSMScoutClient.cpp` publishes the requested target: the description's last node location becomes it, and the requested position is appended as the last polyline point | the polyline, the last instruction position and the native navigation target are produced from one edit; the app-side pin already draws the caller's coordinate, so pin and line agree without an app change; host-testable helpers; symmetric with D1 of `publish-requested-route-start` |
| B draw the destination pin where the polyline actually ends (app-side, `calculatedRouteGeometry`) | the pin would stand on a road node, not where the user asked to go; navigation's target and last instruction would still name the snapped node; contradicts the owner's 2026-12-21 decision (option 1) |
| C change upstream `TransformRouteDataToPoints` to emit the requested coordinate | `RouteData` holds no requested coordinate, so this needs an upstream API change for a client-local presentation decision; largest blast radius; rejected for the same reason as the start's alternative C |

Rationale: the requested coordinate is in hand in the bridge at exactly one place, and the owner chose the
requested coordinate as the route's end. A is the only alternative that keeps one source of truth.

### D2 — Arrival, reroute and turn-around are defined around the appended end

| Alternative | Consequence |
|---|---|
| **A (chosen)** the description's last node becomes the requested target, so the existing rules apply unchanged to it: the 30 m arrival radius measures to the requested target; `RouteStateAgent`'s reroute destination is the requested target; the reached-destination ("turn around") guard keys off that arrival | one end position for polyline, last instruction, arrival and reroute; a driver reaches the pin the route is drawn to; no new radius or special case to explain or measure |
| B keep the native target on the snapped node while the drawn polyline ends at the requested target | arrival fires 30 m around a position the driver was not routed to, and the last instruction/pin disagree with the navigation target; exactly the split this item exists to remove |
| C add a separate off-network arrival radius or disable arrival on a target approach | a second rule for the same "have I arrived?" question, with no measurement to set its bound; the owner's decision asks for the existing rules defined around the appended end, not a new radius |

Rationale: A needs no new navigation code; it changes which coordinate the existing rules read.

### D3 — The target approach enters the cumulative distances at the last node only

| Alternative | Consequence |
|---|---|
| **A (chosen)** after the postprocessors, measure the approach from the routed geometry's last vertex (the snapped target node) to the requested target, add it to the description's last node cumulative distance and set its location to the requested target; earlier nodes are untouched | the last step's leg delta and `distanceFromStart`, the description total and the published total all include the approach once; `total`, the sum of per-step distances and the polyline length agree within the existing 2 % bound; arrival/turn-around rules read the last node and need no further change |
| B offset every node's distance | every earlier node and leg would shift by a distance the route did not travel; breaks the start's own per-step values and "step 0 owns no leg" reasoning |
| C patch only the published total and leave the description distances alone | the step list would disagree with the total and the polyline; the navigation copy of the description would still end at the snapped node so arrival/reroute would use a different target |

Rationale: A is the single place from which total, per-step distances, polyline length and the navigation
target all follow. The last leg gains distance but no routed time — the off-network approach has no routed
speed, symmetric with the start's approach (`publish-requested-route-start` D3). The step's `legTime` and
`timeFromStart` are unchanged; the route-level duration estimate is derived from the total distance as
today.

### D4 — One helper, both native entry points

| Alternative | Consequence |
|---|---|
| **A (chosen)** one dependency-free header `route_target.h` exposes the approach distance, the snap tolerance decision and the last-node distance offset rule; both `calculateRouteWithObjectsWithProfile` and `calculateRouteWithObjectsAsync` call it | the two copies of the pipeline cannot drift; the rule is host-tested without a database or JNI; mirrors the `route_start.h` precedent |
| B patch only `calculateRouteWithObjectsWithProfile` | the legacy/submodule entry point keeps publishing the snapped target — a silent divergence of one JNI contract between two entry points |
| C duplicate the arithmetic in each pipeline block | two places to change and two places to test; the start's D4 rejected the same shape |

Rationale: A applies one rule to both pipelines without touching `ResolveRoutePosition` or upstream.

### D5 — The requested target within the snap tolerance is published unchanged

| Alternative | Consequence |
|---|---|
| **A (chosen)** append the target only when the approach is strictly greater than 1.0 m (the same bound as `kRouteStartSnapToleranceMeters`) | an ordinary route to an on-network target publishes byte-identical geometry to today: no duplicate last point, no zero-length trailing segment; the bound is a decision, not a length, and matches the start |
| B always append the requested coordinate | every route gets a duplicate or sub-millimetre last segment, and the last step and polyline gains a vertex for a target that already was the node |
| C a larger target tolerance (e.g. 30 m, the arrival radius) | would hide real off-network gaps up to the arrival radius while leaving a shorter gap published on the snapped node; mixes two different quantities (arrival bound vs snap bound) |

Rationale: A is the symmetric decision; the red device case places the target tens to hundreds of metres
off the network so the approach is unambiguous.

## Threading and lifecycle

No new thread, dispatcher, scope or lifecycle. `TransformRouteDataToPoints` and the description edits
happen inside the existing `data->dbThread->RunSynchronousJob(...)` after the postprocessors and before
`routeStepCollector.Collect` and before the copy kept for live navigation is stored; the polyline append
happens in the same calculation thread that builds the Java arrays. No reader observes a half-edited
description. No object outlives the call.

## Verification

**Host (no device, no database)**

- `Tests/src/RouteTargetTest.cpp` (C++, host build, registered in `Tests/meson.build` like
  `RouteStartTest`): approach distance for identical points is zero; a point inside the tolerance is not
  appended (including exactly at the tolerance — strict comparison); a point beyond it is; a non-finite
  position yields zero; the offset leaves every earlier node unchanged and adds exactly the approach to
  the last node. Run: `meson test -C hostbuild "Check route target"`.
- The whole JNI geometry path is not host-runnable (the JVM suite loads a symbol-free stub
  `libosmscout_client_java.so`), stated so the host cases are not read as covering it.

**Device (the measurement; phone AVD with the North Rhine-Westphalia map, installed package + test APK)**

- `RouteTargetPositionDeviceTest.publishedTargetIsTheRequestedTargetPosition`: on a route to an
  off-network target, the published polyline's last point and the last step's position are the requested
  target within 1 m, the penultimate point is the snapped route's last vertex, and the final segment is a
  real approach (greater than the tolerance).
- `RouteTargetPositionDeviceTest.targetOnNetworkIsPublishedUnchanged`: a route whose target is a prior
  route's published last vertex publishes that vertex with no extra trailing point and no zero-length
  final segment.
- `RouteTargetPositionDeviceTest.snappedTargetKeepsOneRouteLength`: published total, sum of per-step leg
  distances and drawn polyline length all include the approach and agree within 2 %, and the last step's
  leg distance exceeds the routed part.
- Evidence: JUnit XML copied into `evidence/` (and the item directory), with `run-as … ls files/maps`
  quoted from the same run to prove the map was present (a skip is not a pass).

**Revert-check (task 2.3):** mutate the last-node offset rule so it offsets every node, or drop the last-node
exception; the named `RouteTargetTest` case must fail for the right reason, restore, rebuild, re-run green.
Record both runs.
