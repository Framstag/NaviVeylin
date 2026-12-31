# Proposal — Tesla Destination reads the misspelt socket tag

LOOP-ROUTE: guidelines/DesignNative.md §5b

## Why

**Root cause.** `ChargingStationFeature` registers the `TeslaDestination` socket type with the two misspelt OSM
keys `socket:tesla_detination` and `socket:tesla_detination:output`
(`app/src/main/cpp/libosmscout/libosmscout/src/osmscout/feature/ChargingStationFeature.cpp:111-112`), while
`Parse` adds a socket only when the tag map holds the id the registry handed out for that key (`:159-173`). No
OSM element carries the misspelt key, so the type is parsed onto no station and a car whose plug is a Tesla
Destination socket matches nothing.

**Evidence, verified against the tree (issue #1787).** On base
`5d2615212035f14726e1e9ed912251b9e35b0292` the new case `libosmscout: ChargingStationFeatureTest` fails for the
right reason — the parsed value holds no socket:
`Tests/src/ChargingStationFeatureTest.cpp:61: failed: value->GetSockets().size()==1 for: 0 == 1`, JUnit
`tests="3" failures="1"` (`2026-12-31T21:43:13Z`), recorded in `evidence/red-on-HEAD.log` and
`evidence/red-on-HEAD.xml`. With the two keys spelled `socket:tesla_destination`, the same binary passes:
`All tests passed (6 assertions in 1 test case)`, `tests="6" failures="0"` (`2026-12-31T21:43:47Z`), recorded in
`evidence/green-after-fix.log` and `evidence/green-after-fix.xml`.

**Owning capability and guideline.** `openspec/specs/osmscout-native/spec.md` gains the requirement "The
charging-station feature reads the OSM socket tags". `guidelines/DesignNative.md` §5b owns how a fix lands in the
submodule — one fork commit on `naviveylin-local` plus the pin bump — and it is the section this change routes
to. No guideline section states the tag vocabulary itself: the OSM wiki does, and
`ChargingStationFeature.cpp` is the only file in the tree that names the key (census below).

**Surface.** `./tools/look.sh 'tesla_det|tesla_destination'` prints `LOOK: 4 matches in 3 files`: the two tag
lines in `ChargingStationFeature.cpp`, and `openspec/changes/vehicle-energy-profile/proposal.md:21` and
`design.md:19`, which name the defect and deliberately do not fix it. Surface: 2 lines changed, 1 case added,
2 build-list rows added (`Tests/CMakeLists.txt`, `Tests/meson.build`), 0 fixtures realigned.

## What Changes

- `ChargingStationFeature.cpp` registers `socket:tesla_destination` and `socket:tesla_destination:output` for
  `SocketType::TeslaDestination`.
- `Tests/src/ChargingStationFeatureTest.cpp` is added: a tag map carrying `amenity=charging_station`,
  `socket:tesla_destination=2` and `socket:tesla_destination:output=11 kW` must parse to exactly one socket of
  type `TeslaDestination`, capacity 2, output `11 kW`. It is registered in `Tests/CMakeLists.txt` and
  `Tests/meson.build` so the submodule's own suites run it.
- No parent-repo source, resource or Gradle file changes, and no shipped `openspec/specs/` requirement is
  rewritten: the parent's gate compiles no C++ (`LOOP_GATE_COMPILED_CMD` runs `./gradlew test -PforceTests
  -PjvmTestsOnly`), so the proof is the submodule suite's own case.

## Impact

- Sockets of type `TeslaDestination` now appear on charging-station nodes tagged `socket:tesla_destination`.
  Nothing else about the feature changes: capacity and output parsing, the other eight socket types and the
  `capacity` fallback path are untouched.
- Tag ids are assigned at import time, so a region's database imported before this fix carries the old key and
  shows the type only after a re-import. No parent-repo code reads the type yet — the e-mobility search point
  that will is the reason the mapping has to be right now.
