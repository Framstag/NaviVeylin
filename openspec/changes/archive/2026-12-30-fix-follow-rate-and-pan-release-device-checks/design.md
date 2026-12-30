# Design

## Condition

The two checks item #304 carries are observations on a running build, not a production defect. On base
`ca8870e2ee68a2b2d8274e7d879b6ef47e9c879f` — the base this change was measured on. The branch was rebased
afterwards onto `3f78540236ce953c8e6256b18b7938b44a5ee88f`, which changes no app and no auto source:
`git diff --stat ca8870e2ee68a2b2d8274e7d879b6ef47e9c879f 3f78540236ce953c8e6256b18b7938b44a5ee88f -- app auto`
prints nothing:

- Check 1: one `follow spd=` line per 30 ticks (`AutoMapRendererMotion.kt:209`);
  `EXTRAPOLATION_FRAME_MS = 33L` (`AutoMapRenderer.kt:931`). The measured rate is **12.3 Hz** over a
  124.500 s window (52 lines, 05:59:31.001 → 06:01:35.501) on the current-base automotive debug build.
- Check 2: `reengageFollow` (`AutoMapRendererFollow.kt:245`) anchors the viewport and requests the frame
  when none is pending. The host unit case
  `AutoMapRendererRenderCadenceTest.theFixPathStillDrawsOneFramePerCommit` holds the request count, but
  the observation the item owed is on a real surface.

## Device-side case

`PanReleaseReanchorDeviceTest.panReleaseRequestsTheReanchoredFrame`
(`app/src/androidTest/java/com/naviveylin/auto/render/PanReleaseReanchorDeviceTest.kt:26`) constructs the
renderer through its synthetic-defaults constructor (the Kotlin constructor is internal to `:auto`;
the reflection mask `124` supplies the defaults for `initialLat`, `initialLon`, `initialZoom`,
`initialFollowMode` and `loops`), attaches an `ImageReader` surface with a draining image listener, seeds a
stationary fix, enters pan mode via `MapPanHandler.onPanModeChanged(true)`, scrolls, releases pan, then
switches to a moving fix stream so the follow extrapolation loop is active. It asserts:

- pan mode released and follow re-engaged;
- a fresh frame lands after the release without another scroll;
- the viewport moves away from the panned center on the next follow ticks (to `42.5050069,1.51`);
- the `DeviceCheck` log line records the before/after frames, render calls and both centers.

`DeviceFakeRenderClient` (`app/src/androidTest/java/com/framstag/libosmscout/client/DeviceFakeRenderClient.kt`)
overrides the three render entry points the renderer can call; the frame path uses `renderInto`, so the
fake fills the caller's direct buffer with solid ARGB bytes and returns `true`.

## Gate baseline repair

The gate's first step, `bash tools/check-gate-coverage.sh`, reported
`tracked=19647 named=19445 allowlisted=180 unnamed=22`. The 22 paths were already tracked on base; the
allowlist had no exact row for them. This change rebuilds that table from the tracked paths and adds one
reasoned exact row per path. No wildcard and no measurement semantics change.

## Alternatives eliminated

- A host unit case cannot observe the real `Surface` frame path; the existing host case already covers the
  request count.
- A manual swipe screenshot alone does not record the re-anchored frame's numbers; the instrumented case
  writes the `DeviceCheck` and `follow spd=` lines to logcat.
- Tuning `EXTRAPOLATION_FRAME_MS` is out of scope: the item asks only for the re-measurement, and the
  measured period is dominated by the draw.
