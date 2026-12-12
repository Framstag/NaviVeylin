 # NaviVeylin

Android navigation app built on the [libosmscout](https://github.com/Framstag/libosmscout) ecosystem.

[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=Framstag_NaviVeylin&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=Framstag_NaviVeylin)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=Framstag_NaviVeylin&metric=coverage)](https://sonarcloud.io/summary/new_code?id=Framstag_NaviVeylin)
[![Lines of Code](https://sonarcloud.io/api/project_badges/measure?project=Framstag_NaviVeylin&metric=ncloc)](https://sonarcloud.io/summary/new_code?id=Framstag_NaviVeylin)

## Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| Java | 17+ | Required by AGP 8.7+ |
| Android SDK | platform 36, build-tools 36.0.0 | At `$ANDROID_SDK_ROOT` |
| NDK | 27.0.12077973 | Side-by-side NDK |
| Gradle | 8.9 | Wrapper included |
| CMake | 3.22+ | Bundled with SDK |
| vcpkg | latest | For native C++ deps (optional) |

> **`local.properties`** points to your local SDK/NDK/Java paths.
> It is **not** checked into git — copy `local.properties.template` or let Android Studio generate it.

## Quick Start

```bash
# 1. Add libosmscout submodule + write CMakeLists.txt
./initialize.sh

# 2. Build debug APK (Kotlin/Java only, native stubs)
./gradlew :app:assembleDebug
# → app/build/outputs/apk/debug/app-debug.apk
```

## Full Native Build

To include libosmscout with map rendering and routing:

```bash
# 1. Add libosmscout submodule + write CMakeLists.txt
./initialize.sh

# 2. Cross-compile native dependencies for Android
#    (reads SDK/NDK/Java paths from local.properties automatically)
./setup-vcpkg.sh

# 3. Build full APK with native .so
#    (VCPKG_ROOT is auto-set by setup-vcpkg.sh; override with env var)
./gradlew :app:assembleDebug
```

## Project Structure

```
├── app/                       # Main Android application
│   ├── src/main/
│   │   ├── cpp/               # Native C++ (libosmscout + JNI)
│   │   │   ├── CMakeLists.txt
│   │   │   ├── libosmscout/   # Git submodule
│   │   │   └── placeholder.cpp
│   │   ├── java/com/naviveylin/
│   │   │   ├── di/            # Hilt modules
│   │   │   ├── ui/            # Compose screens (map, favorites, ...)
│   │   │   ├── navigation/    # Nav graph
│   │   │   └── data/          # repos (incl. FavoriteRepository)
│   │   ├── res/               # Resources
│   │   └── AndroidManifest.xml
│   └── build.gradle.kts
├── osmscout-client-java/      # JNI bridge, Java side (local overrides over the submodule sources)
├── auto/                      # Android Auto + AAOS screens (Car App Library)
├── buildSrc/                  # Build-time logic + its own tests (license policy, classification, license assets)
├── licenses/                  # Curated license data: native license map, policy, canonical license texts
├── initialize.sh              # Add submodule + write CMakeLists.txt
├── setup-vcpkg.sh             # Cross-compile native deps via vcpkg
├── AGENTS.md                  # AI agent context
├── .gitignore
├── local.properties           # Machine-specific (not checked in)
├── local.properties.template  # Template for new devs
├── build.gradle.kts
├── settings.gradle.kts
├── gradle.properties
├── gradlew
└── gradle/
```

## Features

The user-facing feature catalogue, the release notes and the store listing are generated from the capability
specs in `openspec/specs/`, so they cannot drift from what the app is specified to do:

| Document | What it is |
|----------|------------|
| [`FEATURES.md`](FEATURES.md) | The feature catalogue, clustered by feature area, for phone and car |
| [`RELEASE-NOTES.md`](RELEASE-NOTES.md) | One entry per release version, listing the user-visible capabilities that changed |
| [`STORE-LISTING.md`](STORE-LISTING.md) | The same version entry as paste-ready store copy, inside the store field's budget (500 characters — the store field's limit, recorded with the item that asked for the document and not measured in this tree; declared once as `listing_budget` in the tool): the changes a user can see first, the rest summarised under one general bullet |

```bash
# Regenerate the catalogue (and the note for a release version; a capability the note would list that no
# bullet of the catalogue carries fails the run, so this is a check as well as a build step)
bash tools/gen-feature-list.sh --release 2026-10-08-1

# Read what the index knows: every capability with its area, visibility and surfaces
bash tools/gen-feature-list.sh --list

# The gate over the classification alone — the shipped specs and the capability ids an open change's delta specs
# introduce, so a line the archive would have owed is due while the change is still open
bash tools/gen-feature-list.sh --check-classification
```

`RELEASE-NOTES.md` and `STORE-LISTING.md` are absent until a release carries a user-visible change: a version with
nothing to report gets no entry rather than an entry saying nothing happened. No document is ever edited by
hand — the next run would discard the edit. The rules are `guidelines/FeatureList.md`; the tool and its data live in
`tools/`.

## Scripts

| Script | What it does |
|--------|-------------|
| `initialize.sh` | Add `libosmscout` submodule, write `CMakeLists.txt` |
| `setup-vcpkg.sh` | Clone vcpkg, bootstrap, install Android deps (reads env from `local.properties`), write toolchain wrapper. Uses `$VCPKG_ROOT` or `./vcpkg` |

## Build Commands

```bash
# Debug builds (mobile = phone + Android Auto projection; automotive = AAOS head units)
./gradlew :app:assembleMobileDebug
./gradlew :app:assembleAutomotiveDebug

# Both flavors at once, all three ABIs
./gradlew :app:assembleDebug

# Play-ready release AABs (both flavors; date-based versionName, bumps versionCode)
./gradlew release

# Unit tests (both flavors) and the JNI bridge JAR
./gradlew test
./gradlew :osmscout-client-java:jar

# Android Auto module (library: screens + NavigationSession)
./gradlew :auto:assembleDebug

# License compliance: policy gate over the generated SBOM, and the logic unit tests
./gradlew :app:checkLicensePolicy
./gradlew -p buildSrc test

# Full clean
./gradlew clean
```

## Release Build

`./gradlew release` produces a signed, Play-ready Android App Bundle:

- **versionName** is generated as `<yyyy>-<MM>-<dd>-<N>` — 4-digit year, zero-padded month/day, and a running number `N` (no leading zeros) that increments per release build on the same day and resets to 1 on a new day
- **versionCode** increments by one on every release build
- Version state persists in `app/release-version.properties` (gitignored, managed by the build — first run starts at `versionCode` 20)
- Only `release` bumps the state; debug/other builds keep the fixed `1.0.0`/19 and never touch it
- Signed with `app/release.keystore` when present (otherwise the build warns and produces an unsigned AAB)
- Output: `app/build/outputs/bundle/release/app-release.aab`

The generated version is available to the app via `BuildConfig.VERSION_NAME` and shown in the About dialog (About → Version).

## Architecture

- **UI**: Jetpack Compose + Material 3
- **Navigation**: Jetpack Navigation Compose
- **DI**: Hilt
- **Persistence**: JSON files (favorites via JNI, settings, search history)
- **Native**: libosmscout via NDK/CMake + JNI (Cairo rendering backend)
- **JNI bridge**: `libosmscout-client-java` (submodule) — produces `libosmscout_client_java.so`
- **Form factors**: Single `app` module, adaptive layouts (phone, foldable, tablet)
- **Android Auto**: Placeholder module, deferred

## Android Auto Diagnostics

When Android Auto fails to start (crash hint, blank screen, or silent return to launcher), gather evidence from two sources:

**1. On-device log** — `filesDir/diagnostics/app.log`, viewable in the phone app (About → Diagnostics) and on the car screen (Root → Diagnostics). Contains session lifecycle events, warmup step markers, and crash traces. Warmup markers localize native crashes: if the log ends at `Building native client` without `Native client ready`, the failure is inside native init. Entries are buffered in memory and written by a worker thread, so a line reaches the file within ~250 ms (the logcat line is immediate) and a crash trace is written synchronously before the process dies.

**2. Phone logcat** — the app runs on the phone for phone-based Android Auto, so the phone is adb-able even though the head unit is not:

```bash
# Native crash backtraces (SIGSEGV etc.) — the Java crash handler cannot capture these
adb logcat -b crash

# Host (gearhead) decision logs + app logs
adb logcat | grep -iE "gearhead|carapp|naviveylin|DEBUG|libosmscout"
```

Correlate the two by wall-clock timestamps. A native crash shows in `-b crash` with no corresponding on-device `CRASH` entry; a host timeout shows the host's force-stop in the gearhead logs.

## Distribution

Install via APK sideloading or alternative stores (F-Droid, GitHub Releases). For Google Play upload, use `./gradlew release` to produce a signed AAB.

### Store images

The Play listing's images are committed and checked, not collected by hand: `store/` holds the icon, the feature graphic
and the screenshots of each Play slot, `store/manifest.json` records every frame with its size and digest, and
`docs/store/` holds one 400 px thumbnail per frame.

| Phone 1080x1920 | Tablet 1440x2560 | AAOS 800x1280 |
|---|---|---|
| [![Phone map](docs/store/phone-01-map.png)](store/phone/01-map.jpg) | [![Tablet map](docs/store/tablet-7-01-map.png)](store/tablet-7/01-map.jpg) | [![AAOS root](docs/store/aaos-portrait-01-root.png)](store/aaos-portrait/01-root.jpg) |
| [![Phone search](docs/store/phone-02-search.png)](store/phone/02-search.jpg) | [![Tablet route](docs/store/tablet-7-04-route.png)](store/tablet-7/04-route.jpg) | [![AAOS navigation](docs/store/aaos-portrait-03-navigation.png)](store/aaos-portrait/03-navigation.jpg) |

What each state shows:

| State | Phone / tablet | Car |
|---|---|---|
| `01-map` / `01-root` | the map at street zoom, day, labels on | the session's root screen over the map |
| `02-search` / `02-map` | the search field with its result list | the map screen at the fix |
| `03-route-panel` / `03-navigation` | the route panel: start, destination, vehicle | navigation with the host's instruction strip |
| `04-route` | the calculated route with distance, duration and steps | — |
| `05-navigation` | navigation with the instruction card | — |

One state, one command — the AVD keeps its maps and the app its state between calls:

```bash
tools/store/capture-phone.sh 04-route                 # a phone frame in store/phone/
tools/store/capture-phone.sh --tablet 04-route        # the same state under both tablet slots
tools/store/capture-auto.sh --serial emulator-5590 02-map   # an AAOS portrait frame
tools/check-store-assets.sh                           # STORE-ASSETS: ok|refused …
```

The rules — the slot table is the one declaration, a frame is a capture of a state and never a hand edit, the manifest
and the thumbnails are derived — are `guidelines/FeatureList.md` §10.

## License

NaviVeylin is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version (**SPDX-License-Identifier: GPL-3.0-or-later**).

This program is distributed in the hope that it will be useful, but WITHOUT
ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
FOR A PARTICULAR PURPOSE. See the LICENSE file for the full license text.

Map data © OpenStreetMap contributors, available under the Open Database
License (ODbL) — see https://www.openstreetmap.org/copyright.
