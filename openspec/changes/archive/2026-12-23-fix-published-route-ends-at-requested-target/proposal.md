# Proposal — fix-published-route-ends-at-requested-target

## Why

The published route ends at the node the router snapped the requested target to, not at the target the
caller asked for. `ResolveRoutePosition` resolves the requested target to a routable node
(`app/src/main/cpp/libosmscout/libosmscout-client-java/src/OSMScoutClient.cpp:7419`) and the requested
coordinate is never read again. `TransformRouteDataToPoints` publishes the geometry up to that snapped
node (`:7626`, `:8213`), the polyline fill only prepends a requested start and adds no end vertex
(`:7650`–`:7671`, `:8238`–`:8259`), and the destination pin is drawn app-side from the caller's own
coordinate (`RouteGeometry.kt:49`). On an off-network target the drawn route stops short of the pin and
the last instruction names a node the user was never taken to.

The owner recorded the decision on 2026-12-21 (option 1): append the caller's requested target coordinate
as a `route_target.h` approach, like `route_start.h`, adding the approach to the route total and the last
step, with arrival and turn-around defined around the appended end.

Phase A evidence:

- **Root cause:** `ResolveRoutePosition` maps the requested target onto a routable node and the requested
  coordinate is discarded; the published geometry, the last instruction position and the app-side pin
  therefore come from two different positions.
- **Red test:** `RouteTargetPositionDeviceTest.publishedTargetIsTheRequestedTargetPosition` fails on HEAD —
  `tests="3" failures="2"` (`evidence/TEST-com.naviveylin.route.RouteTargetPositionDeviceTest.xml`,
  timestamp `2026-12-23T14:01:00`; `evidence/red-on-head-target.md`): the published polyline ends
  118 m from the requested target.
- **Owning requirement:** `osmscout-jni` — *The published route ends at the requested target position*
  (added by this change); the existing *One route length for a calculated route* and *A snapped start does
  not split one route into two lengths* requirements keep holding for the target approach.
- **Guideline section:** `LOOP-ROUTE: guidelines/DesignNative.md §5a` (the native boundary's JNI contract —
  the route publication contract and its route length; §5a gains one bullet for the endpoint rule).

LOOP-ROUTE: guidelines/DesignNative.md §5a
- **Surface:** 20 matches in 12 files for the target-end rule across the bridge, app geometry and specs
  (`./tools/look.sh 'destPosOpt|Nodes\(\)\.rbegin|calculatedRouteGeometry|snapped target|requested target'`),
  counted against 300 worker turns: the change edits 2 bridge entry points, 1 new dependency-free header,
  1 host test file (2 meson lines), 1 device test class, the osmscout-jni spec delta and §5a.

## What Changes

- **The published route ends where the caller asked.** When the requested target lies off the routable
  network, the route result SHALL publish the requested target position as its last polyline point and as
  the position of its last instruction. The routed geometry from the snapped node onward is unchanged.
- **The approach is part of the route the driver is shown.** The drawn polyline, the published total and
  the last step's leg distance all include the approach from the snapped target node to the requested
  target, so `total == sum(per-step distances) == polyline length` keeps holding. The approach contributes
  distance but no routed time — it has no routed speed, symmetric with the start's approach.
- **Arrival and reroute are defined around the appended end.** The description's last node — the node the
  native `RouteStateAgent` takes as its navigation target — becomes the requested target. The arrival
  radius stays 30 m and is measured to the requested target; the reroute destination is the requested
  target; the existing "turn around" guard after arrival (a reached destination is not re-acquired) is
  unchanged and keys off that same report. No new radius, no special off-network rule.
- **A target on the network is published unchanged.** When the requested target's distance to the snapped
  node is at or below the snap tolerance, no extra last point and no zero-length trailing segment is added.
- **The rule lives in the bridge, once.** Both native route entry points —
  `calculateRouteWithObjectsWithProfile` and `calculateRouteWithObjectsAsync` — call the same
  dependency-free helper, mirroring `route_start.h`.

Not in scope:

- **Snap quality.** `ResolveRoutePosition`'s search radius and node/way choice are unchanged.
- **The start end.** Already handled by `publish-requested-route-start`; this change only adds the target
  approach and composes with the start approach.
- **The router's air-line estimate.** Unchanged, still not exposed as a route length.

Additive, not breaking: no JNI signature, Java field or spec requirement is removed; a route whose
requested target is already on the network publishes the same geometry as today. Rollback: revert the
bridge and helper edits; no persisted state or schema is involved.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `osmscout-jni`: new requirement *The published route ends at the requested target position* — the
  requested target becomes the last polyline point and the last instruction position; its approach enters
  the published total and the last step's leg distance; an on-network target is published unchanged; the
  description's last node (arrival/reroute target) becomes the requested target.

## Impact

| Where | What changes |
|---|---|
| `app/src/main/cpp/libosmscout/libosmscout-client-java/src/OSMScoutClient.cpp` (submodule) | both route entry points: move the description's last node location to the requested target, offset its cumulative distance by the approach, append the requested target as the last published polyline point, log the approach in metres without coordinates |
| `app/src/main/cpp/libosmscout/libosmscout-client-java/src/route_target.h` (submodule) | dependency-free helpers: approach distance, snap-tolerance decision, last-node offset rule |
| `app/src/main/cpp/libosmscout/Tests/src/RouteTargetTest.cpp` + `Tests/meson.build` (submodule) | host cases for the helpers and the last-node offset rule |
| `app/src/androidTest/java/com/naviveylin/route/RouteTargetPositionDeviceTest.kt` | on-device measurement on the installed NRW map: off-network target, on-network target, one route length |
| `guidelines/DesignNative.md` §5a | one bullet recording that a calculated route publishes both requested endpoints (start and target) and that the approach enters the length but not the routed time |
| `openspec/specs/osmscout-jni/spec.md` (via delta + archive) | the new endpoint requirement and its scenarios |

Native/JNI form: submodule patch in `libosmscout-client-java`, minimal and upstreamable, with the
dependency-free helper beside `route_start.h`. No new app Kotlin code and no new `RouteEntry` field.

Guidelines: `guidelines/DesignNative.md` §5a and §5b, `guidelines/MapRoute.md` §19, `guidelines/Build.md`
§2/§4, `guidelines/Logging.md` §1 (the diagnostic line carries metres, never coordinates).
