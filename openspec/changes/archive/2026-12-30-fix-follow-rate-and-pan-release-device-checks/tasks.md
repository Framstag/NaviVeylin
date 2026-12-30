# Tasks

LOOP-ROUTE: guidelines/MapCar.md §14

`skip_specs: true` (see `.openspec.yaml`). The change adds two `:app` `androidTest` files and evidence;
no production file changes. The gate covers the compiled test-only delta (`./gradlew test`,
`:app:assembleMobileDebug`, `tools/check-gate-coverage.sh`).

## 1. Check 1 — extrapolation loop rate on the current base

- [x] 1.1 Build the measured base `ca8870e2ee68a2b2d8274e7d879b6ef47e9c879f` automotive debug APK
      and install it over the existing app on `emulator-5556`; record versionCode 19 and
      `lastUpdateTime=2026-12-30 05:58:40`. Verify: app data and maps left intact (no wipe, no uninstall).
      The current base `3f78540236ce953c8e6256b18b7938b44a5ee88f` changes no app or auto source from
      the measured base, so it carries the same app build.
- [x] 1.2 Drive with a moving fix stream for ≥ 100 s and count `follow spd=` lines: 52 lines from
      `05:59:31.001` to `06:01:35.501` = 124.500 s → `(52-1)*30/124.500 ≈ 12.3 Hz`. Evidence:
      `evidence/follow-rate-drive.log`.

## 2. Check 2 — pan-release re-anchor on the device

- [x] 2.1 Add `DeviceFakeRenderClient` (overrides `render`, `renderWithRouteAndPois` and `renderInto`
      with solid pixels into the caller's buffer) and `PanReleaseReanchorDeviceTest`
      (`panReleaseRequestsTheReanchoredFrame`) under `app/src/androidTest/`.
- [x] 2.2 Build `:app:assembleAutomotiveDebugAndroidTest`, install the androidTest APK on `emulator-5556`
      and run `PanReleaseReanchorDeviceTest`: `OK (1 test)` in 2.1 s, `DeviceCheck` log
      `framesBeforeRelease=3 framesAfter=4 renders=3 panned=42.505,1.4482… after=42.5050069…,1.51
      reanchored=true`, and the `follow spd=36.0 …` line with dotted numbers. Evidence:
      `evidence/pan-release-instrument.log`, `evidence/pan-release-logcat.log`.

## 3. Evidence and archive

- [x] 3.1 Copy both logs and the current-base drive screenshot into `evidence/` and the item directory;
      run `bash tools/loop/evidence-check.sh <change> --root .` and fix any refusal.
- [x] 3.2 Archive the change with its delta (`openspec archive --yes`, `skip_specs: true`).
- [x] 3.3 Repair the gate-coverage census baseline: add one reasoned exact row for each of the 22 paths
      reported unnamed by `bash tools/check-gate-coverage.sh`, then verify `unnamed=0`.
