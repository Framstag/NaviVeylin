# Spec Delta — osmscout-native

## ADDED Requirements

### Requirement: The charging-station feature reads the OSM socket tags

`ChargingStationFeature` SHALL register the OSM key `socket:tesla_destination` (and its `:output` suffix) for
`SocketType::TeslaDestination`, so a charging-station node that carries that key yields one socket of that type.

#### Scenario: A Tesla Destination socket key yields a TeslaDestination socket

- **WHEN** a tag map carries `amenity=charging_station`, `socket:tesla_destination=2` and
  `socket:tesla_destination:output=11 kW`
- **THEN** the parsed feature value holds exactly one socket, of type `TeslaDestination`, capacity 2 and output
  `11 kW`
- **Case**: `libosmscout: ChargingStationFeatureTest`
