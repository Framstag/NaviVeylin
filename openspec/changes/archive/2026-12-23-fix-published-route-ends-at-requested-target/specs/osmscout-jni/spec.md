# Spec Delta — osmscout-jni

## ADDED Requirements

### Requirement: The published route ends at the requested target position

A calculated route SHALL publish the caller's requested target as its last polyline point and as its last
instruction's position, not the node the router snapped that target to. The routed geometry up to the
snapped node SHALL be unchanged. The approach from the snapped target node to the requested target SHALL
be the final polyline segment and SHALL be added to the route's published total and to the last step's
leg distance, without adding routed time. The route description's last node — the navigation target the
native arrival, reroute and turn-around rules read — SHALL be the requested target, so the existing 30 m
arrival radius and reroute destination refer to the published end.

#### Scenario: An off-network target is published as the requested position

- **WHEN** a route is calculated to a target position that lies off the routable network, so the router
  snaps it to a node
- **THEN** the published polyline's last point SHALL be the requested target position
- **AND** the position published for the last instruction line SHALL be that same requested target
  position
- **AND** the penultimate polyline point SHALL be the snapped route's last vertex, so the final segment
  is the approach
  (case: `RouteTargetPositionDeviceTest.publishedTargetIsTheRequestedTargetPosition`)

#### Scenario: A target on the network is published unchanged

- **WHEN** a route is calculated to a target position that lies on the routable network within the snap
  tolerance
- **THEN** the published polyline's last point SHALL be the routed last vertex
- **AND** the polyline SHALL NOT carry an additional last point and SHALL NOT carry a zero-length trailing
  segment
  (case: `RouteTargetPositionDeviceTest.targetOnNetworkIsPublishedUnchanged`)

#### Scenario: A snapped target does not split one route into two lengths

- **WHEN** a route whose target was snapped from a requested position is read
- **THEN** the published total, the sum of the per-step distances and the drawn polyline's length SHALL
  all include the approach from the snapped target node to the requested target
- **AND** the total and the sum of the per-step distances SHALL still agree within rounding
- **AND** the total SHALL NOT be published without the approach while the drawn polyline carries it
  (case: `RouteTargetPositionDeviceTest.snappedTargetKeepsOneRouteLength`)
