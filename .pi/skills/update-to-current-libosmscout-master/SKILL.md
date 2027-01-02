---
name: update-to-current-libosmscout-master
description: Updates the libosmscout git submodule (app/src/main/cpp/libosmscout) to the current upstream master commit, merges upstream master into the NaviVeylin-local branch naviveylin-local, pushes that branch to origin, and commits the bumped submodule pointer in the parent NaviVeylin repo. Use when asked to update/bump/sync libosmscout to current master, refresh naviveylin-local, or pull upstream changes into the map rendering stack.
metadata:
  submodule: app/src/main/cpp/libosmscout
  branch: naviveylin-local
  upstream: https://github.com/Framstag/libosmscout
  pull-request: "https://github.com/Framstag/libosmscout/pull/1854 (naviveylin-local → master)"
  parent-commit-style: "Update libosmscout submodule to master (merge into naviveylin-local)"
---

# Update libosmscout submodule

## Background

- The libosmscout submodule (`app/src/main/cpp/libosmscout`) is pinned to a commit in the parent repo, not to a branch. `git submodule status` shows the pinned SHA in parentheses.
- `naviveylin-local` is the NaviVeylin working branch **inside the submodule**. It carries NaviVeylin-specific commits (JNI layer, Android build fixes) on top of upstream master, folded in via merge commits.
- The branch is pushed to origin (`Framstag/libosmscout`) so the new pinned SHA stays fetchable by anyone running `git submodule update`.
- Workflow: fetch upstream master → merge into `naviveylin-local` → push branch → bump parent pointer → commit.
- **PR #1854 is the branch's PR into `master`, and its CI is the authoritative build check** — it runs configurations this repo never builds locally (see *Configuration parity*). A green local Android build is not evidence that the branch is healthy.

## Usage

Fastest path — run the bundled script from the repo root:

```bash
./.pi/skills/update-to-current-libosmscout-master/scripts/update-libosmscout.sh [--check-non-marisa]
```

The script does full preflight checks (clean trees, initialized submodule), fails safely on merge conflicts (aborts the merge, no forced pushes), verifies the remote branch has not moved before pushing, and prints a summary plus the follow-up checklist. `--check-non-marisa` additionally compiles the JNI translation unit in the non-marisa configuration (see *Configuration parity*) by temporarily forcing `#undef OSMSCOUT_HAVE_LIB_MARISA`, then restores the file from a backup.

The preflight tolerates the **submodule gitlink as the only parent change** — that is the expected state when re-running after a conflicted merge: resolve and commit the merge inside the submodule, then re-run the script to do the push, the parity check, and the parent bump. Any other parent change still blocks the run.

Prefer the script unless manual control is needed.

## Manual steps (equivalent)

```bash
# 1. Preflight: clean parent + submodule, submodule initialized
git status --porcelain
git -C app/src/main/cpp/libosmscout status --porcelain

# 2. Fetch upstream
git -C app/src/main/cpp/libosmscout fetch origin --prune

# 3. Checkout local branch (submodule HEAD is usually detached)
git -C app/src/main/cpp/libosmscout checkout naviveylin-local
git -C app/src/main/cpp/libosmscout merge --ff-only origin/naviveylin-local

# 4. Merge upstream master into naviveylin-local (creates merge commit).
#    Conflicts are expected in libosmscout-client-java/ — see "Conflict handling".
git -C app/src/main/cpp/libosmscout merge origin/master --no-edit

# 5. Before pushing: confirm the remote branch has not moved (see Pitfalls #1)
git -C app/src/main/cpp/libosmscout ls-remote origin naviveylin-local
git -C app/src/main/cpp/libosmscout merge-base --is-ancestor <remote-sha> HEAD   # must hold for a fast-forward

# 6. Push branch so the new SHA exists on origin
git -C app/src/main/cpp/libosmscout push origin naviveylin-local

# 7. Bump pointer in parent repo
git add app/src/main/cpp/libosmscout
git commit -m "Update libosmscout submodule to master (merge into naviveylin-local)"
```

## Conflict handling

Conflicts are the normal case, not the exception: upstream and NaviVeylin both extend the JNI layer. The script aborts the merge on conflict (`merge --abort`) — never force-push and never discard the NaviVeylin-local side.

**Recipe (all three files conflict the same way every time):**

1. Inspect with `git diff --name-only --diff-filter=U`, then read the conflict hunks:
   `grep -n "^<<<<<<<\|^=======\|^>>>>>>>" <file>` + the surrounding lines.
2. Expect these shapes:
   - `NavigationPosition.java` — NaviVeylin adds local fields/ctor parameters (e.g. `wayType`) exactly where upstream adds its own (`wayName`/`wayRef`). Resolution: **keep ours** per hunk; upstream's additions usually already sit in the non-conflicting context.
   - `RoadInfo.java` — add/add: both sides created the file. Compare `git show :2:<file>` (ours) and `git show :3:<file>` (theirs); they are frequently identical apart from javadoc. Take upstream's (`git checkout --theirs -- <file>`) unless NaviVeylin has real API differences.
   - `OSMScoutClient.cpp` — content conflict around our plumbing (ctor signature `(...Ljava/lang/String;)V`, `wayTypeJ` local refs, includes) vs upstream's new API. Resolution: **keep ours per hunk**.
   - `libosmscout-client/src/osmscoutclient/MapManager.cpp` — not a conflict in every merge, but it carries a
     NaviVeylin-local commit that must survive one: `LookupDatabases()` reads each candidate's data format
     version and skips a directory whose version differs from `FILE_FORMAT_VERSION` (issue #716, change
     `fix-basemap-scan-format`). Upstream may rework the same scan; when it does, keep the version read and
     the skip, and re-run `meson test -C hostbuild "Check map manager"` — its cases are
     "A scan skips a database whose data format this build does not read" and "A database whose data format
     version cannot be read stays published".
3. For the `.cpp` do NOT use `git checkout --ours` on the whole file: it would also drop upstream's *non-conflicting* changes from that file. Resolve hunk-by-hunk instead — e.g. strip markers keeping the `HEAD` side:
   ```bash
   awk '/^<<<<<<< /{keep=1; next} /^=======$/{if(keep){keep=0; drop=1; next}} /^>>>>>>> /{drop=0; next} !drop{print}' \
     file > file.resolved && mv file.resolved file
   ```
4. **Verify what you kept**, per file:
   - `git diff origin/master -- <file>` → should show ONLY the NaviVeylin-local intent (e.g. just the `wayType` addition).
   - `git diff HEAD -- <file>` → should show ONLY upstream's additions (or nothing).
   - No markers left: `grep -c '^<<<<<<<\|^>>>>>>>\|^=======$' <file>` → 0.
5. `git add` the resolved files, then commit the merge (`git commit -F -` with a message listing each resolution — that message is the review artifact on PR #1854).
6. Re-run the *Configuration parity* check: a hunk kept from our side can sit inside `#ifdef OSMSCOUT_HAVE_LIB_MARISA` and break the non-marisa CI build.

## Burn-down: measuring what the branch still costs

Upstreaming NaviVeylin's libosmscout work is what keeps this branch cheap: a feature that lands on
upstream `master` can be resolved as "theirs" at the next merge, and those lines never conflict
again. The conflict surface is therefore exactly the **residual diff**:

```bash
# the whole cost of carrying naviveylin-local, in one line
git -C app/src/main/cpp/libosmscout diff --shortstat origin/master HEAD
```

The script prints this figure in its summary; treat it as a burn-down metric and re-check it after
every update. It includes upstream's `style`-independent noise only if we carry it — e.g. a duplicated
`#include` that upstream has once is pure residual and belongs in the bin, not in a PR.

**Recorded baselines** — append a row after every update, so the next run reports a delta instead of a
bare number:

| date | `naviveylin-local` | upstream `master` | residual |
|---|---|---|---|
| 2026-10-10 | `4f701f1ee` | `0205b359e` | 19 files, +2127/-124 |
| 2026-10-11 | `b37a54f73` | `a2050dfa4` | 0 files, +0/-0 — the trees are identical (`git diff --quiet origin/master HEAD`), so the branch now costs nothing: PR #1773's `cmake`, `cmake + maven`, `meson` and `meson + maven` jobs all pass |
| 2026-10-16 | `d09e50e22` | `b8926ae0a` | 22 files, +1728/-189 — the merge carried 16 upstream commits and one conflict (17 hunks, all in `OSMScoutClient.cpp`, all resolved to upstream). Upstream had landed the same work as a refactor (PRs #1888 routing-profile max speed, #1890 type-icon entry point), so the *local* side of those two features is gone: `NAVIVEYLIN_TYPE_ICON_FIT`, both inline fit scales, the byte-vector pixel packing and the file-local `ResolveMaxSpeedKmh()` (deleted in the merge commit) are replaced by `naviveylin::TypeIconFitScale`/`TypeIconArgbWord` (`type_icon_pixels.h`) and `naviveylin::ResolveProfileMaxSpeedKmh` (`routing_profile_speed.h`). Measured against the 2026-10-10 row the residual is smaller, but the row above it (0 files) was already stale when this run started: 21 local commits landed after `b37a54f73`, led by the search-request lifecycle (`search_breaker.h`), the label-wrapping bounds and the route-failure kinds. The push then exposed the lifecycle's own unfinished edge: three *upstream* JavaScout callers still used the pre-lifecycle search shapes, so the merge's `cmake + maven` and `meson + maven` jobs failed on `FavLocationDialog.java:668` (`long` cannot be converted to `String`) — a break that predates the merge (pre-merge tip `dff960e34` lacks the 3-arg native too) and cannot be checked locally, because the maven job compiles JavaScout against a client jar built from the submodule. Follow-up commit `d09e50e22` moves the three callers to `beginSearch`/`cancelSearch` and the generation-carrying overloads (+12/-6, the 3 extra files above), verified with the job's own `mvnw package -DskipTests` (red on HEAD, green after) and `mvnw test-compile` |
| 2026-10-27 | `df16752f5` | `2ed39d803` | **3 files, +7/-3** (from 22 files/+1728/-189) — the merge carried 56 upstream commits and seven conflicts, and upstream had absorbed *every* piece of the branch's residual: `search_breaker.h` and `route_failure_kind.h` arrive as upstream files (add/add, identical but for the doc header, resolved "theirs"), the JNI client's search lifecycle and `ResolveTypeDescription` are upstream's, the label-wrapping block became `naviveylin::LabelLineBoundsForBuffer` (`render_label_bounds.h`), and 11 of the 12 `OSMScoutClient.cpp` hunks differed only in a spec name in a comment. What remains is two parent-repo CMake fixes and nothing else: `cmake/ProjectConfig.cmake` (`cmake_path(GET … PARENT_PATH)` is a no-op on the CMake 3.22 the AGP ships → `get_filename_component(… DIRECTORY)`) and `libosmscout/CMakeLists.txt` (the generated `CoreFeatures.h` addressed in the build dir) — both are the next upstream candidates. The third file is a *single blank line* in `SimpleRoutingService.cpp` (upstream has two before the attachability comment, the merge kept one): pure artifact, left in place only because dropping it pushes a new tip and re-runs the whole PR for whitespace. Two traps this run: the merge produced the same attachability block *twice* in `SimpleRoutingService.cpp` without a conflict (a redeclaration error, invisible until compiled), and `:app:checkNativeParity` stopped on upstream's new `setDescriptionLanguage(String)`, whose builder field `OSMScoutClient.cpp` reads by name — a missing field hands a null `jfieldID` to `GetObjectField` at `build()`, so the override mirrors both (parent commit `64ecd62a`). Verified: parity gate, marisa and forced non-marisa single-ABI builds, the maven recipe (`package`/`test-compile` green), and PR #1773's `cmake`, `cmake + maven`, `meson`, `meson + maven` jobs — the four that failed in the 2026-10-16 row now pass |
| 2026-10-27 (run 2) | `67aa2c69f` | `af6798d0e` | **3 files, +7/-3 — unchanged**: `df16752f5` carried upstream's `af6798d0e` (4 commits, PR #1910 `client-route-step-model`) as a clean merge with no conflict, because the branch's residual holds no route-step code to defend — upstream's landing shrank the *future* conflict surface, not the present one. The two parent CMake fixes and the one `SimpleRoutingService.cpp` blank line remain the whole cost, neither of them touched. Verified: pointer equals `origin/naviveylin-local`, `:app:checkNativeParity` green, `--check-non-marisa` PASS, then `:app:assembleMobileDebug` (arm64-v8a) recompiled the merged JNI TU in the *marisa* configuration (`libosmscout_client_javad.so` newer than the restored `.cpp`), and the route/navigation/service unit suites green. Free of charge from the merge: `RouteInstruction` gained `junctionRef`, `junctionName`, `destinations`, `wayType` and `maxSpeed` as nullable manoeuvre facts and `libosmscout-client-java` now publishes `RouteStep` as a structured step model — both additive; the parent's `:osmscout-client-java` overrides needed no change |
| 2026-11-08 | `e0b011d5a` | `9fd3a1e62` | **47 files, +2806/-35** — the merge carried 40 upstream commits (PRs #1911–#1919) and three conflicts, all comment-level except two hunks: 10 of the 12 `OSMScoutClient.cpp` hunks differ only in the spec name quoted (`osmscout-jni` → `route-description`) or a design reference, and the two code hunks are the `avoidUnpaved` table, which upstream moved into `naviveylin::` (`routing_profile_speed.h`: `kAvoidUnpavedGradeFactor`, `kAvoidUnpavedMinSpeedKmh`, `AvoidUnpavedGradeSpeedsKmh` — identical semantics to ours) → resolved "theirs", dropping our file-local duplicates. `Tests/src/RouteStartTest.cpp` and `libosmscout-client-java/src/route_start.h` are add/add whose sides differ only in the spec name and the provenance header → "theirs". The residual is *larger* than the 3-file row above because the branch itself grew after that row was measured, not because this merge kept more: the local commits after `67aa2c69f` added the toll feature (`TollFeature.{h,cpp}`, `TypeConfig.{h,cpp}`, `RouteNode.h`'s `ObjectVariantData::TollBit`/`IsToll`/`GetGrade`, `RoutingProfile.{h,cpp}`, `GenRouteDat.{h,cpp}`, `stylesheets/{map,motorways}.ost`, `guidelines/FileFormatVersion.md`, the `SetAvoidTolls` pricing in the JNI client — 353 lines, kept but not enabled), the live-guidance look-ahead in `RouteStepBuilder.{h,cpp}` plus its 200 test lines (297; ours is newer than upstream's fixed window) and three openspec change archives with their evidence (2176). Only two local artifacts remain outside those features: `libosmscout/CMakeLists.txt`'s two `TollFeature` registrations and the known single blank line in `SimpleRoutingService.cpp`. Retired upstream in this merge: the parent-repo `cmake/ProjectConfig.cmake` fix (`cmake_path(GET … PARENT_PATH)`), one of the two upstream candidates the 2026-10-27 row recorded. `FILE_FORMAT_VERSION` is 27 on both sides, so no installed database is invalidated. Trap this run (pitfall 10): the merge kept *both* declarations of the `RouteStartTest` meson target, which no C++-side review shows as a conflict. Verified: `meson setup --reconfigure hostbuild` exits 0 with the target declared once, the four merged suites build and pass under gcc, `:app:assembleMobileDebug` (arm64-v8a) recompiled the merged JNI TU in the marisa configuration, `:app:checkNativeParity` green, `--check-non-marisa` PASS, and `cmake + maven`, `meson + maven`, `cmake` and the sanitizer jobs green on the pushed tip. Re-running the failed jobs turned the piper jobs green, which confirms they were the CDN's, not the branch's (pitfall 11): what stays red is `Compose smoke` (supercronic `curl … 504`), the Visual Studio `cmake` job (vcpkg `Cache service responded with 400`) and the piped onnxruntime download in the two Qt6 jobs. `SonarCloud Code Analysis` is a real verdict on the branch's own new code though — its annotations name the residual toll work (`RouteNode.h`'s `TollBit`/`GetGrade` byte handling and `0x7F`, `RoutingProfile.h`'s redundant type and missing `tollPenaltyFactor` overload) — so that one is a debt in the local feature, to settle there and not here |
| 2026-11-21 | `c89db28f7` | `d476c2cd3` | **49 files, +3209/-38** (from 47 files/+2806/-35) — 15 upstream commits (PRs #1913 navigation-instructions, #1932 suggested-lanes, #1933 style-lookup clamp, #1936/#1937 CI) merged with **zero conflicts**, so nothing was absorbed and nothing was lost. The residual grew because the branch itself grew after the 2026-11-08 row: `ef02e7b02` (the toll bit and the grade mask as bytes rather than magic numbers), `901127b84` (`CarryDestination` — a motorway enter or change carries the destination of the node it was decided at, `RoutePostprocessor.{h,cpp}` +30) and its 200-line test `c7ac5846c`; upstream's navigation-instruction rework touched none of those lines. `FILE_FORMAT_VERSION` is 27 on both sides — no installed database invalidated. Checked before the push: no conflict markers, no duplicate `Tests/meson.build` executable name (pitfall 10, empty), `:app:checkNativeParity` green, `--check-non-marisa` PASS, `:app:assembleMobileDebug` (arm64-v8a) recompiled the merged JNI TU (`.so` 17 s newer than the restored `.cpp`). PR #1854 after the push: `cmake`, `meson`, `cmake + maven`, `meson + maven`, both sanitizer jobs, `clang and meson`, `sonar, gcc and meson` and `Ubuntu+android - Build` green; four red, none the merge's — `SonarCloud Code Analysis` (the residual toll debt, unchanged from the row above), the two MSYS jobs (`Setup MSYS/MINGW64` fails before any compile with `error: target not found: mingw-w64-x86_64-skia`, a pacman-mirror gap), and `gcc and meson with Qt6` on `Check tile data conversion performance` (`0.632575 <= 0.5566392` — the same test failed the same way on the pre-merge tip `c7ac5846c` on 2026-11-14, so it is a pre-existing timing flake, not the diff). Trap this run: the push was rejected with `GH007: Your push would publish a private email address`, because the merge commit was created with the repo-local `tim@framstag.com` while every branch commit carries `Framstag@users.noreply.github.com` (pitfall 12) |

| 2026-11-28 | `dcf817b04` | `fe30a5ca6` | **51 files, +3329/-44** (from 49 files/+3209/-38) — 20 upstream commits (PRs #1934 instruction-repeating fix, #1935 proposed-bicycle import, #1938 MSYS UCRT64 migration, #1939 inconsistent/oneway-changing lane suggestions, #1940 lane-evaluation improvements incl. `explicitTurn` and a Prague-Troja groundtruth route) merged with **zero conflicts**, so again nothing absorbed and nothing lost. The growth is exactly the local commit that landed after the 2026-11-21 row: `d1fefc13e` ("a motorway entry through a link is the entry, not the turn", `RouteStepCollector.{h,cpp}` + `RouteStepModelTest.cpp`, +120/-6 in 3 files, 2 of them new to the residual) — upstream's lane work touched none of those lines. `FILE_FORMAT_VERSION` is 27 on both sides — no installed database invalidated. Checked before the push: no conflict markers, no duplicate `Tests/meson.build` executable name (pitfall 10, empty), no `MISSING` JNI symbol (the three hits `searchLocations`/`cancelSearch`/`searchLocationByForm` are mangled overloads, confirmed by `grep -c '_<name>__'`), `--check-non-marisa` PASS, `:app:assembleMobileDebug` (arm64-v8a) recompiled the merged JNI TU in the marisa configuration (`.so` 21 s newer than the restored `.cpp`), `:app:checkNativeParity` unchanged. PR #1854 after the push: **22 green**, `Publish images` skipped (normal on a PR), **one red — `SonarCloud Code Analysis`, 8.0% duplication on new code**, which is the *same* verdict the pre-merge tip `d1fefc13e` carried (its duplication being the residual toll/avoid-unpaved evidence files: `AvoidUnpavedProbe.cc` 603, `TollProbe.cc` 326, the two `*BridgeProbe.java`), so it is the local feature debt and not the merge. The two MSYS jobs that were red on the pre-push tip (`gcc and cmake`, `gcc and meson`, both dying in `Setup MSYS/MINGW64` before any compile) are **green now**: upstream's #1938 moved those jobs to UCRT64, which retires the pacman-mirror gap the 2026-11-21 row recorded. The merge commit author was already `Framstag@users.noreply.github.com`, so pitfall 12 did not bite |
| 2026-12-13 | `385dbc870` | `9a6624b14` | **57 files, +4466/-45** (from 51 files/+3329/-44) — 15 upstream commits merged with **one conflict, and it was our own duplicate**: upstream landed the same serve bound as PR #1949 (`9dbc769ba`, filed against NaviVeylin #1322 while this session was landing it locally), so `nginx-serve-main.conf` and `nginx-serve.conf` are byte-identical on both sides (`git diff origin/master -- scripts/mapgen/` empty) and `mapgen_image.yml`'s "Check the server configuration before it is started" step conflicted only on three lines upstream does not carry — the `grep` holding `limit_rate` above the origin's measured 5.95 MB/s. Resolved as upstream's for the whole step and both confs, with that grep re-applied after it. Kept from ours with no upstream counterpart: the requirement "The serve image bounds one client's share of the link" and its four scenarios in `openspec/specs/mapgen-container/spec.md`. The pre-merge figure read 116 files/+32230/-5123 and was **not** a burn-down regression: our branch carried a duplicated vendored `libosmscout-client-java/include/osmscoutclient/json/json.hpp` (24 596 lines) that upstream had already consolidated into `dependencies/nlohmann_json/nlohmann/json.hpp`; our side never modified it, so the merge applied upstream's deletion and no `#include` referenced the old path (`grep -rn 'json.hpp'` names only `<nlohmann/json.hpp>`), which halves the residual. The growth against the 2026-11-28 row is the local work since it — the serve commits, which now also exist upstream, and the items between. `FILE_FORMAT_VERSION` is 27 on both sides — no installed database invalidated. Verified: no conflict markers, no duplicate `Tests/meson.build` executable name (pitfall 10, empty), the three `MISSING` JNI hits are the known mangled overloads (`grep -c '_<name>__'` → 1, 1, 2), `--check-non-marisa` PASS, `:app:assembleMobileDebug` (arm64-v8a) green with `libosmscout_client_javad.so` 32 s newer than the restored `.cpp`; the merge commit's author is the noreply address (pitfall 12 did not bite). PR #1854's 21 checks were still **pending** when this row was written — the merge tip `385dbc870` is what they measure, so this row carries no CI verdict. Parent commit `88d7424c`, left unpushed per SKILL.md step 7 |
| 2027-01-02 | `3086d0f62` | `3309d57c4` | **53 files, +4288/-61** (from 57 files/+4466/-45) — 2 upstream commits merged with **zero conflicts**, so nothing was absorbed and nothing lost; the residual grew only by the local work since the 2026-12-13 row (the charging-station socket-tag fix `64070f7d3` and two CI repairs below). The merge itself is the smallest this skill has recorded: `3309d57c4` carries the upstream side of the serve bound and two style commits. **Two defects the previous rows could not see, both exposed by this run's checks:** (1) the socket-tag case this session added for #1787/#1786 used `osmscout::TagIdInvalid`, which does not exist — `TagRegistry::GetTagId` answers `osmscout::tagIgnore` (id 0) for an unregistered name, and the Android build compiles only the JNI translation unit, so **no local check could read that line**; (2) `-Xdoclint:all` made two javadoc `{@link #renderWithRouteAndPois(…)}` references errors (both omitted the trailing `int routeColor`), so the client jar never built — and that was **pre-existing on the tip before the update** (`64070f7d3` carried the same 17 red jobs), not the merge's. Both fixed in the submodule (`08cfcc372`, `6ea66079e`), verified with the jobs' own targets: `ninja -C hostbuild` exits 0 and `meson test -C hostbuild 'Check ChargingStation socket parsing'` passes. Then the **maven jobs** went red, which is pitfall 9 exactly: `JavaScout/src/main/java/com/framstag/libosmscout/MapRenderer.java:469` passed a route colour but no dpi and matched no overload — fixed to the 14-parameter convenience form (`3086d0f62`) and verified with the recipe (jar the API from the working tree, install it, `./mvnw -B -DskipTests package` exits 0). **What stays red, and is neither the merge's nor this run's:** `Check navigation agents` fails on `Tests/src/NavigationAgentTest.cpp:407` (`abscissa` 0.25 against `Approx(0.0)`), reproduced on **`68281a687` — the pin before this update** — as well as on the new tip, so it is the branch's residual behaviour; one failing case reds **14 of 21** check-runs at their `Run tests` step while the build succeeds. Filed as NaviVeylin `#1909`. `FILE_FORMAT_VERSION` is 27 on both sides — no installed database invalidated. Verified: upstream contained, pointer equals `origin/naviveylin-local`, the three `MISSING` JNI hits are the known mangled overloads, `--check-non-marisa` PASS, `:app:assembleMobileDebug` (arm64-v8a) green with the merged TU compiled (`libosmscout_client_javad.so` 09:00 vs source 08:57:38). Parent commit `fdf0fc2a0` landed through PR `#1908` after its checks went 7/7 green |

How to retire residual, cheapest first:

- **Artifact, zero intent** (duplicated includes, formatting left over from an earlier merge): drop
  it in the submodule directly.
- **Refactor of an upstream file with no NaviVeylin behaviour** (e.g. a table-driven rewrite of an
  upstream test): do not upstream it — resolve the next merge with `git checkout --theirs -- <file>`.
- **Small self-contained fix** (a guard, a colour, an API field): one focused PR upstream at a time;
  each merge then resolves that hunk as "theirs".
- **Larger local-only class** (the favourite store, the path registry): a real upstream PR, usually
  together with the JNI entry points and tests that use it — this is the biggest win, and it is what
  finally stops the recurring `OSMScoutClient.cpp` conflicts.
- **Retired upstream candidate: the single-open path validation** (was the 2026-09-29 pending
  candidate). `IsOpenableDatabaseDirectory()`, `DatabasePathRegistry::RegisterOpenable()` and the
  `openDatabase` use of them (submodule commit `041996945`, change `fix-open-database-path-validation`,
  spec `map-render`) are on upstream `master` as of the 2026-10-11 bump — `grep -rl RegisterOpenable`
  finds it in four files of the merged tree — so the recurring `DatabasePathRegistry.{h,cpp}` and JNI
  conflict no longer has a local side to defend. Resolve it as "theirs" from now on. The same applies
  to the rest of the old residual: `IsValidUtf8`, `moveFavorite`/`FavoriteLocationService::MoveFavorite`,
  the `wayType`/`RoadInfo` fields on `NavigationPosition`, the per-request projection DPI and the
  per-source search candidate budgets all live upstream now.

Do **not** rewrite or force-push `naviveylin-local` to "clean up": parallel sessions rewrite this
branch, PR #1854 is the review artifact, and old commits left in history cost nothing — only the
diff matters.

## Configuration parity: marisa vs non-marisa (the silent CI break)

`libosmscout-client-java/src/OSMScoutClient.cpp` gates its text-index (free-text) code on `OSMSCOUT_HAVE_LIB_MARISA`.

- **Our Android build always defines it** — vcpkg ships marisa (`vcpkg-overlays/`, `setup-vcpkg.sh`), so the non-marisa code path is *never compiled locally*.
- **The PR's CI mostly does not have marisa**: the `meson` and `cmake` jobs log `Run-time dependency marisa found: NO`. Anything that is only correct in the marisa configuration breaks there (2026-09-19: a helper defined under `#ifdef` but used outside it → `error: use of undeclared identifier 'freeTextLimitReached'` in `cmake + maven`, `meson`, `meson + maven`).

**Rule:** every `#ifdef OSMSCOUT_HAVE_LIB_MARISA` region must compile in *both* configurations. Check by forcing the macro off for this translation unit (the file must be restored afterwards):

```bash
# insert right after the include block (anchor: #include <osmscout/navigation/Engine.h>)
#   // TEMP non-marisa check
#   #undef OSMSCOUT_HAVE_LIB_MARISA
./gradlew :app:assembleMobileDebug -Pandroid.injected.build.abi=arm64-v8a
# then remove the two lines again (git -C app/src/main/cpp/libosmscout diff must be empty)
```

`--check-non-marisa` automates exactly this (backup + `trap` restore + restore verification). Note it is a real native build: ~10-30 s with a warm Ninja/CMake state, up to ~5 min when the edit invalidates the native build graph — run it detached or with a generous timeout, and **do not kill it mid-build**: a hard kill can leave the simulation in the tree, recover with
`git -C app/src/main/cpp/libosmscout checkout -- libosmscout-client-java/src/OSMScoutClient.cpp`
(the script's `trap` handles normal exits and errors, and it verifies the restore afterwards).

Quick static aid before compiling: track the guard depth of the suspicious symbols — a use at depth 0 is a bug:

```bash
awk 'NR>=3600 && NR<=3830 {if (/^#ifdef OSMSCOUT_HAVE_LIB_MARISA/) g++; if (/^#endif/) g--; \
  if (/freeTextEntries|freeTextLimitReached|seenOffsets|TextSearchIndex/) printf "%d guard=%d %s\n", NR, g, $0}' \
  app/src/main/cpp/libosmscout/libosmscout-client-java/src/OSMScoutClient.cpp
```

## After the update

1. Upstream really merged: `git -C app/src/main/cpp/libosmscout merge-base --is-ancestor origin/master HEAD` (must succeed).
2. Pointer moved: `git submodule status` — the SHA must equal `git -C app/src/main/cpp/libosmscout rev-parse naviveylin-local`.
3. Native API consistency (the parent's JNI overrides must still link): every `public native` in `osmscout-client-java/src/main/java/com/framstag/libosmscout/client/*.java` needs a JNI symbol in the merged `.cpp`:
   ```bash
   sed -n 's/.*public native [^ ]* \([A-Za-z0-9_]*\)(.*/\1/p' osmscout-client-java/src/main/java/com/framstag/libosmscout/client/*.java | sort -u |
     while read m; do grep -q "_${m}(" app/src/main/cpp/libosmscout/libosmscout-client-java/src/OSMScoutClient.cpp || echo "MISSING $m"; done
   ```
   **Overload gotcha:** an overloaded method is name-mangled (`Java_..._searchLocations__Ljava_lang_String_2IJ(`), so a `MISSING` line may be a false positive — confirm with `grep -n "<name>"` in the `.cpp` before acting.
4. Configuration parity: `--check-non-marisa` (or the manual recipe above).
5. Smoke build, single ABI to stay fast: `./gradlew :app:assembleMobileDebug -Pandroid.injected.build.abi=arm64-v8a`. Verify it *really* compiled the merged C++: `:app:buildCMakeDebug[arm64-v8a]` executed (not UP-TO-DATE) and a fresh `libosmscout_client_javad.so` under `app/build/intermediates/cxx/Debug/*/obj/arm64-v8a/` — note the debug suffix: the unsuffixed `libosmscout_client_java.so` exists only in the release variants (`stripped_native_libs/<variant>Release/…`), so a check for that name finds nothing on a debug build and reads as "not fresh" on a perfectly good build.
6. **PR checks** (authoritative) — resolve the branch's PR number first rather than trusting the one
   written here: the branch has carried at least two (1773, closed 2026-09-26; 1854, the live one), and a
   number baked into this document goes stale silently.
   ```bash
   gh pr list -R Framstag/libosmscout --head naviveylin-local --json number,state,url
   gh pr checks <number> -R Framstag/libosmscout
   gh api "repos/Framstag/libosmscout/commits/<new-sha>/check-runs?per_page=100" \
     --jq '[.check_runs[] | .conclusion // .status] | group_by(.) | map("\(.[0])=\(length)") | join("  ")'
   ```
   Compare against the jobs that failed *before* the push; report the delta, not just "green". Before
   blaming the diff, read the failed job's own line — `gh api
   repos/Framstag/libosmscout/check-runs/<id>/annotations` names the step, and
   `repos/Framstag/libosmscout/actions/jobs/<id>` names it as `steps[].conclusion`. A red
   `SonarCloud Code Analysis` is a quality-gate verdict on *new* code: its annotations point at the line
   (`path:line` plus the rule), so an issue it finds in the residual — e.g. the toll work's
   `RouteNode.h` byte handling — is the branch's, not the merge's.
7. Pushing the **parent** commit is a separate decision — the script leaves it unpushed. Ask the user or follow repo convention.
8. Residual burn-down: `git -C app/src/main/cpp/libosmscout diff --shortstat origin/master HEAD` —
   compare with the previous update and note what shrank (see *Burn-down*).
9. **A bump that moves the data format version invalidates every installed database on every device.**
   `FILE_FORMAT_VERSION` (`libosmscout/include/osmscout/TypeConfig.h`, see the submodule's
   `guidelines/FileFormatVersion.md`) is the whole compatibility contract: a database written by the previous
   build cannot be opened by this one. After such a bump, re-download the basemap *and* the regions on each
   phone, head unit and AVD that carries installed maps (through the app's map manager), and re-take the
   device evidence you keep — a render or footprint number measured against the old data is not comparable.
   The app now refuses such a basemap instead of handing it to the native reader, so the diagnosis reads:

   ```
   D Diag/WARMUP: Basemap not registered: <dir>/types.dat names data format 26, this build reads 27
                  — download the basemap again
   ```

   Read that line as **stale data, not an app defect** (issue #23): the map manager's basemap section names the
   same two versions and the remedy. A region in the same state is not refused by the app — it is refused by the
   native open, with `does not have the expected format version! Actual N, expected: M` — and is repaired the
   same way, by re-downloading it.

## Pitfalls

1. **A parallel session can force-rewrite `naviveylin-local`.** 2026-09-19: this branch was pushed as a fast-forward and then replaced by a peer's *copies of the same two JNI commits* (same messages, different SHAs) on an older upstream base — `git fetch` showed a forced update, and the peer tip did not contain the incoming upstream commits. Never trust the local remote-tracking ref for this: run `git ls-remote origin naviveylin-local` immediately before pushing and require `merge-base --is-ancestor <remote-sha> HEAD`. If it moved, merge the two lines (`git merge origin/naviveylin-local`, then push the merge — again a fast-forward). Two sessions must not both "claim" the same uncommitted JNI edits; one session owns the submodule update.
   **The safety copy that rewrite left behind, `backup-naviveylin-local-262e7de56`, was audited on
   2026-10-10 and retired** — so a `backup-*` ref is insurance to audit, not evidence of lost work. Neither
   mechanical test decides it: `git cherry` over-reports (pitfall 8), and `git apply --check`/`-R --check`
   classified all ten of its commits as *unclear*, applying in neither direction because the patches are
   511 commits old. What settles it is **line-level presence** — for each added line, test whether the pushed
   branch's version of the same file contains it (a real file, never a pipe into `grep -q`: under
   `set -o pipefail` the writer dies of SIGPIPE and *every* line scores absent — a measured `0/73` for a real
   `73/73`). Result: the four local fixes came back 73/73, 2/2, 381/386 and 910/962, with the identical
   `IsValidUtf8` helper still at `OSMScoutClient.cpp:3453`; the rest were upstream cherry-picks/merges or the
   old line's superseded seed (`setMapDpi` → `withPhysicalDpi` plus the per-render `dpi`), so nothing was
   lost.
2. **`git checkout --ours <file>` during a merge discards upstream's non-conflicting changes** in that file. Only safe when the file's diff vs `origin/master` is exactly the local intent — verify with `git diff origin/master`.
3. **A green local Android build says nothing about the marisa-less configuration** (see above). This is the most common way this branch turns PR #1854 red.
4. **JNI overloads are name-mangled** — symbol greps produce false "MISSING" hits; confirm before "fixing" anything.
5. **Submodule edits are not built by CI or fresh clones until pushed**; keep the submodule tree clean and push the branch *before* the parent bump (the parent's pinned SHA must exist on origin).
6. **The non-marisa check temporarily edits a tracked file.** On a normal or failing exit the script restores it via `trap` and then asserts a clean `git status`; only a hard kill (or a full disk) can leave the `#undef` behind — `git -C app/src/main/cpp/libosmscout checkout -- libosmscout-client-java/src/OSMScoutClient.cpp` puts it back, and `git status` must be empty before you continue.
7. **A merge can surface a latent parent-repo CMake bug, and the failure looks like the merge's fault.**
   2026-10-11: the non-marisa check failed at `:app:configureCMakeDebug[arm64-v8a]` with
   `Imported target "Freetype::Freetype" includes non-existent path
   ".../vcpkg/installed/arm64-android/include/freetype2"`. The preset in
   `app/src/main/cpp/CMakeLists.txt` had been stale since the initial import (the vcpkg freetype port
   2.14.x moves the headers to `include/` + `include/freetype/`,
   `vcpkg/ports/freetype/portfile.cmake`), and nothing validated an imported target's include dirs
   until upstream's `libosmscout-map/CMakeLists.txt` linked `Freetype::Freetype` through the map
   target's interface. Fixed with the correct prefix plus `FORCE` (a stale `CMakeCache.txt` keeps a
   non-FORCE `set(... CACHE)` value). Read the first `error:`/`CMake Error` in the log before blaming
   the merge, and remember a *configure* failure is not a compile failure.
8. **`git cherry` over-reports local commits.** A feature upstream landed independently keeps our
   commit on the `+` (not-upstreamed) side, because the patch shapes differ — e.g. `moveFavorite`,
   the POI multi-database determinism fix, `getRoadAt`/`RoadInfo`, `wayType`. Measure the *residual
   diff* (`git diff --shortstat origin/master HEAD`), never `git cherry`, when judging what the
   branch still carries.
9. **The `maven` jobs compile JavaScout against a client jar built from the submodule, so no local
   Android build can see a Java API break.** 2026-10-16: the push of `f03066468` left `cmake + maven`
   and `meson + maven` red on `FavLocationDialog.java:668` (`long` cannot be converted to `String`),
   while the local non-marisa check and the single-ABI smoke build were green. The API change was the
   branch's own (`9725fe9a6` replaced `searchLocations(String, int, long)` and the boolean-cancel
   overload with generation-carrying forms plus `beginSearch`/`cancelSearch`), and three *upstream*
   JavaScout callers were never updated — pre-existing on the branch, first seen because CI had not run
   on the branch tips before (`check-runs` for the pre-merge tip is empty). Reproduce it locally without
   the whole CMake install by jarring the API from the working tree and running the job's own commands,
   which is also the red-on-HEAD proof:

   ```bash
   M=app/src/main/cpp/libosmscout
   javac -nowarn -d /tmp/cj-classes $(find $M/libosmscout-client-java/java -name '*.java')
   jar cf /tmp/libosmscoutclientjava.jar -C /tmp/cj-classes .
   (cd $M/JavaScout && ./mvnw -B install:install-file -Dfile=/tmp/libosmscoutclientjava.jar \
     -DgroupId=net.sf.libosmscout -DartifactId=libosmscout-client-java -Dversion=1.0-SNAPSHOT -Dpackaging=jar)
   (cd $M/JavaScout && ./mvnw -B -DskipTests package && ./mvnw -B test-compile)
   ```

   `package -DskipTests` compiles main sources only, so a stale *test* caller (here two test files using
   the old shapes) also needs `test-compile`. Both jarring and the install are required — compiling
   JavaScout against a stale installed jar hides the break entirely.

10. **A clean merge can keep a duplicate build declaration, and the conflict list shows nothing.**
   2026-11-08: `Tests/meson.build` ended up with *two* identical `RouteStartTest = executable(…)` blocks —
   ours (added with the route-start helper) and upstream's (added when the same helper landed there) —
   syntactically identical and far apart in the file, so the merge resolved them as two additions and
   reported no conflict. Meson aborts the whole configure with
   `Tests/meson.build:995:17: ERROR: Tried to create target "RouteStartTest", but a target of that name already exists.`,
   which turned `meson`, `gcc and meson`, `gcc and meson with Qt6` and `sonar, gcc and meson` red in one
   push while every C++-side check was green; `Tests/CMakeLists.txt` declares the same target once, so
   only meson broke. Catch it before the push — `meson setup --reconfigure hostbuild` (exit 0 proves the
   graph) — and after a merge that could double a declaration, ask directly:

   ```bash
   sed -n 's/^\([A-Za-z0-9_]*\) = executable(.*/\1/p' Tests/meson.build | sort | uniq -d
   ```

   An empty result is the pass; a duplicate is also a duplicate `install: true` rule, so remove the local
   block rather than reordering.

11. **A CI job that dies in a minute is infrastructure, not the branch.** 2026-11-08, one push produced
   seven red jobs whose steps never reached a compiler: `Install libpiper` failed with
   `CMake Error at CMakeLists.txt:212 (find_library): Could not find ONNXRUNTIME_LIB using the following
   names: onnxruntime` (the workflow clones `OHF-Voice/piper1-gpl` unpinned, and that project downloads
   onnxruntime with a `file(DOWNLOAD)` that checks no status, so a failed download surfaces as a missing
   library), the mapgen image build died on `curl: (22) The requested URL returned error: 504` fetching
   supercronic, and the Visual Studio job's `Restore from cache and install vcpkg` failed with
   `Cache service responded with 400`. All three are release-download/CDN or cache-service errors inside
   the same fifteen minutes, and upstream's own tip had last run green six days earlier. Name the failed
   *step* before attributing anything to the merge —
   `gh api repos/Framstag/libosmscout/check-runs/<id>/annotations` does it in one line — then re-run the
   failed jobs (`gh run rerun <run-id> --failed`) and look at the diff only if the same step fails again.

12. **A merge commit authored with the repo-local address is refused at push time.** 2026-11-21:
    `git push origin naviveylin-local` was rejected with
    `remote: error: GH007: Your push would publish a private email address.` — the merge commit
    GitHub created locally carried `Tim Teulings <tim@framstag.com>` (this clone's `user.email`),
    while every commit already on the branch carries `Framstag@users.noreply.github.com`, which is
    the account's protected address. Nothing on the branch changes; only the new commit is refused.
    Fix in place, keeping both parents (a fast-forward is preserved, nothing rewritten):

    ```bash
    GIT_COMMITTER_EMAIL='Framstag@users.noreply.github.com' \
      git commit --amend --no-edit --author='Tim Teulings <Framstag@users.noreply.github.com>'
    git rev-list --parents -1 HEAD   # both parents still there
    ```

    Check the identity before the first push of a run rather than after a rejection:
    `git log -1 --format='%an <%ae> | %cn <%ce>'` against
    `git log -1 --format='%ae' origin/naviveylin-local`.

## Notes

- Submodule not initialized (fresh clone): `git submodule update --init --recursive` first.
- Stylesheets come from the submodule's `stylesheets/` dir and are copied at build time — a bump automatically carries new styles into the next APK.
- Upstream's `openspec/` docs/specs arrive with the merge and are part of the diff; do not be surprised by several thousand added lines in `git diff --stat`.
- This skill is versioned with the project (`.pi/skills/update-to-current-libosmscout-master/`); copy the directory to `~/.pi/agent/skills/update-to-current-libosmscout-master/` to make it available across projects.
