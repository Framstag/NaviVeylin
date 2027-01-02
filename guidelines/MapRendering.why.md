# MapRendering — the rationale

This is the rationale layer of `guidelines/MapRendering.md`: the history, the derivation, the dated
measurements and the rejected alternatives behind the rules the base document states, read against the
numbered section the base document carries. An anchor here names a section number the base document
carries.

## §1 Render Pipeline Architecture — the anchor's history and measurements

The blit seam's history, excised from §1a:

- The screen's previous inline `OverrunWindow.shiftPx(…, activeFollowAnchor.fx,
  activeFollowAnchor.fy)` call site was invisible to every case and needed two fixes in one day
  (issue #18, 2026-09-27).
- A caller that rebuilds the state around the preset is refused; the guard reads the code around the
  seam call, so `offsetFor(ui.copy(resolvedAnchor = ResolvedAnchor(ui.activeFollowAnchor.fx,
  ui.activeFollowAnchor.fy)), …)` fails it (measured 2026-10-21: `callSiteRawReads=2`, mutated run red).

## §4 Render Coalescing / Throttling

The latency baseline the follow-refresh rule was tuned against, excised from §4:

- **Measured on a physical phone 2026-12-26** (Pixel 8, release build, steady 50 km/h north-up,
  `mag` 16.0, issue #124): the follow render latency is **0.11 s** (median 112 ms, p95 <= 125 ms over
  17 landings, request `renderMap` -> landed `frontBufferFlow`) — ~20x faster than the emulator's
  1.5-2.7 s, and only ~4.7 px of drift against the 240 px margin's 108 px reserve. The known-latency
  branch therefore computes `1 - 4.7/240 - 0.10 = 0.88`, which `coerceIn(MIN_SHARE, MAX_SHARE)` clamps
  back to the `MAX_SHARE` (0.55) default already in use — **the latency term needs no tuning** — and no
  clamp was observed (0 pinned intervals against the emulator's 29 %).

