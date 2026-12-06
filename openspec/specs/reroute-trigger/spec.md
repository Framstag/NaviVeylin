# Reroute Trigger Specification

## Purpose

Defines when the system triggers a reroute after the vehicle leaves the planned route: fast first trigger, a distance-based fast path for clear deviations, a post-reroute cooldown to prevent cascades, and preserved noise guards.

## Requirements

### Requirement: Fast first reroute trigger
When the vehicle leaves the planned route, the system SHALL confirm the deviation and start a reroute within 10 seconds of the first off-route detection, provided GPS accuracy is acceptable and no tunnel/no-signal guard is active. The engine's own confirmation floor SHALL be 4 seconds of continuous off-route reporting, so that the native engine's 5-second off-route hold plus that floor stays inside the 10-second bound.

#### Scenario: Consistent deviation triggers fast reroute
- **WHEN** the vehicle is off-route and the navigation engine has reported off-route state for at least 4 seconds
- **THEN** the system SHALL start a reroute calculation from the current position to the destination

#### Scenario: Transient deviation does not trigger reroute
- **WHEN** the vehicle is off-route for less than 4 seconds and then returns to the route
- **THEN** the system SHALL NOT start a reroute

#### Scenario: End-to-end latency bound on either surface
- **WHEN** the vehicle leaves the planned route while navigation is active on the phone screen or on the car screen
- **THEN** the system SHALL start a reroute calculation within 10 seconds of the off-route state beginning

### Requirement: Distance-based fast path
When the vehicle's distance from the active route polyline exceeds 30 meters, the system SHALL confirm the deviation on the first off-route report and start the reroute within 5 seconds of first detection.

#### Scenario: Large deviation triggers immediate reroute
- **WHEN** the vehicle is more than 30 meters from the active route polyline and the navigation engine reports off-route
- **THEN** the system SHALL start a reroute calculation within 5 seconds of the first off-route report

#### Scenario: Marginal deviation uses normal confirmation
- **WHEN** the vehicle is between 20 and 30 meters from the active route polyline
- **THEN** the system SHALL apply the standard confirmation (4 seconds) rather than the fast path

### Requirement: Post-reroute cooldown
After a confirmed reroute, the system SHALL NOT confirm another reroute within 25 seconds, even if the vehicle remains off-route, to prevent cascading recalculations.

#### Scenario: No cascade after reroute
- **WHEN** a reroute has been confirmed and the vehicle is still off-route within 25 seconds
- **THEN** the system SHALL NOT start another reroute calculation

#### Scenario: Cooldown expires
- **WHEN** more than 25 seconds have passed since the last confirmed reroute and the vehicle is still off-route
- **THEN** the system SHALL allow a new reroute confirmation

### Requirement: Noise guards preserved
The reroute trigger SHALL keep the existing noise guards for every surface: reroute requests with GPS accuracy worse than 100 meters SHALL be ignored, and reroute requests within 30 seconds after a tunnel or no-GPS-signal state SHALL be ignored. These guards SHALL be applied by the single navigation engine, not per surface.

#### Scenario: Poor accuracy blocks reroute
- **WHEN** GPS accuracy is worse than 100 meters
- **THEN** the system SHALL ignore off-route reports and SHALL NOT start a reroute

#### Scenario: Tunnel exit blocks reroute
- **WHEN** the vehicle was in a tunnel or no-GPS-signal state within the last 30 seconds
- **THEN** the system SHALL ignore off-route reports and SHALL NOT start a reroute

#### Scenario: Same guards while driving on the car surface
- **WHEN** navigation runs on Android Auto or Android Automotive OS and GPS accuracy is worse than 100 meters
- **THEN** the off-route report is ignored under the same rule as on the phone

### Requirement: Phone and Android Auto parity
Reroute trigger timing SHALL behave identically on the phone UI and on Android Auto / Android Automotive OS, because exactly one navigation engine applies one policy to the session that every surface renders. No surface SHALL apply its own thresholds, interval gate or confirmation rule.

#### Scenario: Same trigger on both surfaces
- **WHEN** the vehicle deviates from the route while navigation is active on either the phone or the car screen
- **THEN** the reroute SHALL be triggered with the same timing on both surfaces

#### Scenario: One policy for the session, not one per surface
- **WHEN** a navigation session is displayed on both surfaces at the same time
- **THEN** the same single reroute policy decides whether and when a reroute starts
- **AND** no second confirmation or interval rule exists for either surface

#### Scenario: Confirmed deviation reroutes on the car surface
- **WHEN** navigation runs on the car surface and the deviation is confirmed by the engine policy
- **THEN** the reroute starts with the same confirmation timing as on the phone

### Requirement: A reached destination is not re-acquired

While the shared navigation state reports the destination reached, the engine SHALL refuse an off-route reroute
request: no route calculation SHALL start, the reroute gate SHALL be reset, the rerouting state SHALL NOT be
published, and the reached fact SHALL stay set. A new navigation SHALL restore the reroute path unchanged, because
starting a navigation clears the fact.

#### Scenario: An off-route report after arrival re-acquires nothing

- **WHEN** the destination of the running navigation was reached and the engine receives an off-route reroute request
  that the fast path and the confirmation floor would otherwise accept
- **THEN** the engine SHALL start no route calculation, SHALL publish no rerouting state, and the shared state SHALL
  still report the destination as reached
- **Case**: `NavigationEngineRerouteTest#anOffRouteReportAfterArrivalReacquiresNothing`

#### Scenario: A differing destination is refused while the fact is set

- **WHEN** the destination of the running navigation was reached and an off-route reroute request names a different
  destination
- **THEN** the engine SHALL start no route calculation, because the session's reached destination is the one a reroute
  of this callback can carry: the confirmation replaces a request's destination with the session's own whenever the
  state holds one
- **Case**: `NavigationEngineRerouteTest#aDifferingDestinationIsRefusedAfterArrival`
