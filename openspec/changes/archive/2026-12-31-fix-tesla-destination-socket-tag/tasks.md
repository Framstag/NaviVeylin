# Tasks — Tesla Destination reads the OSM socket tag

Reference: `proposal.md` for the evidence and the surface count, `design.md` for the single fix, and
`guidelines/DesignNative.md` §5b for the section that owns how a fix lands in the submodule. No Gradle build is
owed: no parent-repo compiled file changes, so the proof is the submodule suite's own case and the structural
checks the gate's plan names stand in.

## 1. The red case, before the fix

- [x] 1.1 `app/src/main/cpp/libosmscout/Tests/src/ChargingStationFeatureTest.cpp` — add the case
      `ChargingStation Parse reads socket:tesla_destination as TeslaDestination`: a tag map carrying
      `amenity=charging_station`, `socket:tesla_destination=2` and `socket:tesla_destination:output=11 kW`
      parses to exactly one socket of type `TeslaDestination`, capacity 2, output `11 kW`.
      Verify: built against the base library the case fails at
      `Tests/src/ChargingStationFeatureTest.cpp:61: failed: value->GetSockets().size()==1 for: 0 == 1` —
      `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml` (`tests="3" failures="1"`,
      `2027-01-01T01:15:50Z`). — *spec: osmscout-native, "A Tesla Destination socket key yields a
      TeslaDestination socket"*

## 2. The fix

- [x] 2.1 `app/src/main/cpp/libosmscout/libosmscout/src/osmscout/feature/ChargingStationFeature.cpp` — respell
      the `TeslaDestination` rows from `socket:tesla_detination` / `socket:tesla_detination:output` to
      `socket:tesla_destination` / `socket:tesla_destination:output` (`:111-112`); no other row changes.
      Verify: the same binary now passes — `evidence/green-after-fix.log`, `evidence/green-after-fix.xml`
      (`tests="6" failures="0"`, `2027-01-01T01:16:05Z`).

## 3. The case runs in the submodule's own suites

- [x] 3.1 `app/src/main/cpp/libosmscout/Tests/CMakeLists.txt` — one
      `osmscout_test_project(NAME ChargingStationFeatureTest SOURCES src/ChargingStationFeatureTest.cpp)` row
      beside the `HighwayMilestoneFeatureTest` template row.
- [x] 3.2 `app/src/main/cpp/libosmscout/Tests/meson.build` — the matching `executable(...)` and
      `test('Check charging-station socket tag parsing', ChargingStationFeatureTest)` registration.
      Verify both: configured with `-DOSMSCOUT_BUILD_TESTS=ON -DOSMSCOUT_BUILD_IMPORT=ON
      -DOSMSCOUT_BUILD_CLIENT=ON` (configure rc=0, `evidence/build-cmake-case.log` shows
      `[3/3] Creating executable symlink Tests/ChargingStationFeatureTest`), then
      `ctest -R ChargingStationFeatureTest` exits 0 — `evidence/green-cmake-registered.log`,
      `evidence/green-cmake-registered.xml` (`tests="1" failures="0"`, `2027-01-01T02:16:16`).
      The three JUnit files in `evidence/` were rewritten by `normalize-junit.py` (kept in the item's
      scratch directory, not in the tree) so every `<testsuite>` tag carries `tests=` before `failures=`, the
      order the project's evidence checker reads; only attribute order changed, the failure body and the
      timestamps are the run's own. The reporters' raw output is kept beside them as `*.catch2.xml` (Catch2) and `*.ctest.xml` (CTest).

## 4. Route, checks and evidence

- [x] 4.1 The owning document is `guidelines/DesignNative.md` §5b — the change's markdown carries
      `LOOP-ROUTE: guidelines/DesignNative.md §5b`. The tag vocabulary itself is owned by the OSM wiki; the
      census `./tools/look.sh 'tesla_det|tesla_destination'` (`LOOK: 4 matches in 3 files`) finds no guideline
      that states it, and the two change documents it lists name the defect without asserting the mapping.
- [x] 4.2 `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-31-fix-tesla-destination-socket-tag --root .` —
      PASS (C1–C6; one `file:line` is report-only unresolved: the bare `:159-173` citation, a range on the
      file named earlier in the same paragraph).
- [x] 4.3 Classification — this change introduces no capability id of its own: its only `specs/` id is
      `osmscout-native`, which `tools/feature-list/specs.json` already carries
      (`area: build-tooling`, `userVisible: false`, `surfaces: []`). No row is owed.
- [x] 4.4 The deterministic checks the gate's plan names, each run from the change root and each rc=0:
      `tools/check-gate-coverage.sh`, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
      `tools/check-case-names.sh`, `tools/check-todo-references.sh`, `tools/check-openspec-hygiene.sh` (this
      change reads `#1787`) and `tools/tests/check-openspec-hygiene-selftest.sh` —
      `evidence/structural-checks.log`.
- [x] 4.5 Rework round: the branch's tree had lost all four submodule writes (`Tests/src/ChargingStationFeatureTest.cpp`
      absent, both registrations absent, `ChargingStationFeature.cpp:111-112` still misspelt), so they were re-applied
      and every evidence file above was re-taken against the tree this round's gate measures rather than carried over
      from an earlier tree. The run's base `5d2615212` is an ancestor of the branch head, so this round owed no rebase;
      `evidence/gate-evidence-stale.md` was withdrawn because the evidence it declared stale is now this tree's own.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-31-fix-tesla-destination-socket-tag --root .`
      PASS (C1–C6).
- [x] 4.6 Second rework round (this attempt): the same four writes were absent again
      (`git -C app/src/main/cpp/libosmscout status --porcelain` listed only
      `Tests/src/ChargingStationFeatureTest.cpp` — as a parked copy under
      `.pi/issue-loop/items/1787/submodule-app_src_main_cpp_libosmscout-files/` — and no tracked change), so they were
      re-applied from that parked copy plus the three tracked edits, and every tally above was re-taken:
      red `tests="3" failures="1"` at `Tests/src/ChargingStationFeatureTest.cpp:61` (`0 == 1`), green
      `tests="6" failures="0"`, CMake registration built and `ctest -R ChargingStation` 1/1 passed. The rebase the run
      asked for was a no-op: `git merge-base --is-ancestor 599ef7ac6 HEAD` holds, so the branch already takes its base
      and no conflict existed to resolve.

## 5. Landing — a person's, not this loop's

- [ ] 5.1 The four writes live in the submodule and the loop cannot land one: `tools/loop/run.sh:447-453` records that
      a submodule with dirty content is dirt the outer tree cannot commit, that it never commits inside the submodule,
      and that it parks the difference beside the item instead. So the commit
      (`git -C app/src/main/cpp/libosmscout commit`) and the pin bump it owes
      (`guidelines/DesignNative.md` §5b, "the submodule is pinned and kept clean"; `tools/check-submodule-pin.sh`)
      are a person's step. Verify: `git -C app/src/main/cpp/libosmscout status --porcelain` lists the four writes and
      the parent's gitlink still reads `68281a687` — the module is dirty and unpinned, which is the state this round
      hands over.
