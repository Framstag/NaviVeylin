# car-host-fault-isolation — deltas

## MODIFIED Requirements

### Requirement: Bounded host-facing traffic while not visible

While the car app is not the visible car app the system SHALL bound what it sends the host: the
ongoing notification SHALL be re-posted only when its host-visible content changed, trip metadata
SHALL stay content-deduplicated, and a session that is not started SHALL NOT push or pop car screens,
request template refreshes, or change the host navigation state. Guidance updates themselves SHALL
continue while navigating. Independently of visibility, a template SHALL only be rebuilt when its
displayed content changes materially — the current step or manoeuvre, the street name, the lane
state, a distance bucket, or the displayed arrival minute — and a template asset that the host
receives per rebuild (the lane-guidance image) SHALL be reused while the state it renders is
unchanged. A host mutation that was scheduled while the session was started SHALL be discarded when
it would run after the session stopped or ended, instead of being applied to a host connection that
no longer carries this session.

#### Scenario: No content change while backgrounded

- **WHEN** the app is backgrounded with navigation active and the manoeuvre, the distance bucket, the current road, the remaining distance and the arrival time are unchanged
- **THEN** no notification is re-posted
- **AND** no trip metadata is published

#### Scenario: Guidance progresses while backgrounded

- **WHEN** the distance to the next manoeuvre crosses a reporting threshold, or the manoeuvre changes, while the app is backgrounded
- **THEN** the notification content and the trip metadata are updated for the new guidance

#### Scenario: Stopped session mutates no host state

- **WHEN** the car session is stopped (app backgrounded) and the navigation state changes
- **THEN** no screen is pushed or popped, no template refresh is requested, and no host navigation-state call is made by the session

#### Scenario: Driving continues in the background

- **WHEN** the app is backgrounded with navigation or free driving active
- **THEN** position, guidance and the notification content keep updating until the mode ends

#### Scenario: Guidance update within the same displayed bucket

- **WHEN** a position update arrives while navigating and the manoeuvre, the street name, the lane state and the displayed distance bucket are unchanged
- **THEN** no template is rebuilt and no new template asset is sent to the host

#### Scenario: Arrival estimate inside the displayed minute

- **WHEN** a position update arrives while navigating and the arrival estimate shifts by less than the minute the host's ETA card displays
- **THEN** no template is rebuilt and no new template asset is sent to the host
- **Case**: `NavigationTemplateMapperTest#hasStateChanged_ignoresASubMinuteArrivalEstimateChange`

#### Scenario: Arrival estimate across the displayed minute

- **WHEN** a position update arrives while navigating and the arrival estimate crosses into the next displayed minute
- **THEN** the template is rebuilt with the new arrival time
- **Case**: `NavigationTemplateMapperTest#hasStateChanged_detectsAnArrivalEstimateChangeAcrossTheDisplayedMinute`

#### Scenario: Lane guidance with unchanged lanes

- **WHEN** a template is rebuilt while the suggested lanes and the lane list are unchanged
- **THEN** the lane-guidance image sent for the step is the one already built for that lane state
- **AND** a change of the lane state produces an image matching the new state

#### Scenario: Lane guidance state changes

- **WHEN** the lane list or the suggested lanes change while lane hints are active
- **THEN** the host instruction panel shows an image matching the new lane state

#### Scenario: Deferred mutation after the session ended

- **WHEN** a host mutation was scheduled while the session was started (for example an error overlay's delayed auto-dismiss) and the session stops, is destroyed, or loses its host connection before it runs
- **THEN** no host call is made for that mutation
- **AND** the local state it would have cleared is cleared without touching the host
