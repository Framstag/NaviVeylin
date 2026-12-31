# Design — Tesla Destination reads the OSM socket tag

## Root cause

One mechanism: the literal keys the feature registers are misspelt. `ChargingStationFeature`'s
`socketTagsMap` registers `socket:tesla_detination` and `socket:tesla_detination:output` for
`SocketType::TeslaDestination` (`libosmscout/src/osmscout/feature/ChargingStationFeature.cpp:111-112` in the
submodule), and `Parse` (`:159-173`) adds a socket only when the tag map holds the `TagId` the registry handed
out for that key. The OSM wiki spells the key `socket:tesla_destination`; no element carries the misspelt key,
so the type is parsed onto no station at all.

## The single fix

1. **`libosmscout/src/osmscout/feature/ChargingStationFeature.cpp`** — the two keys become
   `socket:tesla_destination` and `socket:tesla_destination:output`. Nothing else in the file, the map's shape,
   the capacity parsing or the other eight socket types changes.
2. **`Tests/src/ChargingStationFeatureTest.cpp`** — one `TEST_CASE` that parses a tag map carrying
   `amenity=charging_station`, `socket:tesla_destination=2` and `socket:tesla_destination:output=11 kW` and
   asserts one socket, `TeslaDestination`, capacity 2, output `11 kW`. It fails on the base (0 sockets) and
   passes with the two keys respelled.
3. **`Tests/CMakeLists.txt` and `Tests/meson.build`** — the case is registered as `ChargingStationFeatureTest`
   so the submodule's own suites run it; without the registration the case would exist and be run by nobody.

## Blast radius

| File | Change |
|---|---|
| `app/src/main/cpp/libosmscout/libosmscout/src/osmscout/feature/ChargingStationFeature.cpp` | the two tag keys, 2 lines |
| `app/src/main/cpp/libosmscout/Tests/src/ChargingStationFeatureTest.cpp` | new file, 67 lines, one case |
| `app/src/main/cpp/libosmscout/Tests/CMakeLists.txt` | one `osmscout_test_project` row |
| `app/src/main/cpp/libosmscout/Tests/meson.build` | one `executable` + one `test` registration |
| `app/src/main/cpp/libosmscout` (gitlink) | the pin bumps to the branch's commit carrying the four files above |

No parent-repo source, resource, Gradle or shipped-spec file changes: no Kotlin/Java reads
`ChargingStationFeatureValue`, so `ChargingStationFeature`'s sockets surface only through the importer, and the
parent's gate compiles no C++ (`LOOP_GATE_COMPILED_CMD` runs the JVM unit suite).

## Rollback

Revert the submodule commit that carries the fix and bump the pin back; the parent repo's tree is byte-identical
otherwise. An imported region keeps the `TagId` it stored at import time, so a database imported while the
misspelt key was registered keeps that id (and still shows no socket); the visible effect of a rollback is the
old behaviour, the feature type never being parsed.

## Alternatives the evidence eliminated

- **A JVM/Gradle unit test.** The parent's gate (`./gradlew test -PforceTests -PjvmTestsOnly`) never compiles
  or loads the C++ feature code, so no JVM case can observe the key list; it would be green on the defect.
- **A shell case over the source text.** `grep`ping the file for the corrected spelling asserts the file's
  bytes, not the item's claim — that a tag map carrying `socket:tesla_destination` yields a `TeslaDestination`
  socket. It would pass even if `Parse` never consulted the key.
- **Keeping both spellings registered.** It would make the misspelt key a live alias for a tag no OSM element
  carries, leaving a phantom `TagId` on every imported database and a second vocabulary entry to maintain; the
  census found no consumer of the misspelt spelling, so there is nothing to keep compatible with.
- **Reading the sibling `Type2Combo`/`socket:type1_combo` row into this change.** A separate mechanism on a
  separate line, filed apart (named in `openspec/changes/vehicle-energy-profile/proposal.md`); one root cause
  per item.
