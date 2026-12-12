# Design — the store set is captured, committed and checked

## Decisions

### D1 — The slot truth is one table, read by both halves

*Chosen:* `tools/store/slots.tsv`, one row per slot (`slot`, `directory`, `width`, `height`, `min_frames`, `profile`),
read by `awk` in `tools/store/lib.sh`, by the check, and by the selftest that copies it into a fixture.

*Alternatives eliminated:*

- **The sizes as shell constants in the capture scripts.** Two scripts would carry a size each, and the check a third;
  the AAOS rows would then be duplicated exactly where the item's measurement says they must not be guessed.
- **The manifest as the only declaration.** The manifest is *derived* (D3), so it cannot hold a slot that has no frames
  yet — and a slot with no frames is precisely the state this change starts in.

The table is readable by both `awk` (capture, check) and `jq` (nothing here needs it), so the row is the only copy.

### D2 — The display is set to the slot's size; the frame is captured 1:1

*Chosen:* `wm size <w>x<h>` per invocation, then `screencap`, then the width and height are read back from the bytes
that landed. A mismatch with the slot refuses the frame.

*Alternatives eliminated:*

- **Capture at the AVD's own size and downscale.** The phone AVD is 1080x2400 (2.22:1) — outside Play's 2:1 ceiling — so
  the capture must change shape anyway, and a resampled map label is a different artefact from a rendered one. It also
  makes the frame's text quality a function of the resampling filter.
- **Crop the AVD's 1080x2400 to 1080x1920.** It throws away the app's bottom panel, which is where the route summary and
  the navigation strip are.

The density is derived from the width in the same function (`420` at 1080, `320` at 1440, `160` for the two AAOS
profiles), so a new slot row needs no second number and a tablet reads as a tablet to the app.

### D3 — The manifest is derived, never authored

*Chosen:* `store_rebuild` in `tools/store/lib.sh` walks the slot directories and rewrites `store/manifest.json` after
every shot, and it writes the 400 px thumbnails in the same pass.

*Alternatives eliminated:*

- **A hand-kept manifest.** It drifts on the first re-shoot, and the check that reads it would then be checking a
  document rather than the set.
- **No manifest, the tree as the contract.** Then a frame's *state* and its digest are unrecorded, and the store's upload
  order (the file-name order) is the only thing a reader can recover.

The check then reads both directions, which is what makes the derivation visible: a hand edit reddens a case.

### D4 — One state per invocation

*Chosen:* `capture-phone.sh 04-route` drives from the map screen to that one frame and stops.

*Alternatives eliminated:*

- **One long run that captures every state.** A single failed tap costs the whole run, and re-running it re-boots
  nothing but re-drives everything — on the tablet size one state already takes about forty seconds.
- **Checkpointing a long run.** A checkpoint file has to be validated against the tree, which is the manifest's job done
  twice.

The cost is that each state re-drives from `app_reset`, which is why that reset is the flow's first line and why every
tap is resolved from a fresh dump.

### D5 — The car frames are driven by OCR of the frame just taken

*Chosen:* `tesseract` reads the screenshot, the row's own word (a state list entry names it) gives the centre, and the
session is confirmed from `Diag/SESSION`.

*Alternatives eliminated:*

- **`uiautomator dump`.** The car host draws its templates into a `SurfaceView`; the dump returns the harness with empty
  texts (`guidelines/BuildNative.recipes.md` §10a). Measured, not assumed.
- **Remembered coordinates.** They are a function of the profile size, and this change photographs two profile sizes with
  one script.
- **Deep links only.** They reach the map screen but not the root list or the search screen, which are two of the three
  states.

### D6 — The gate refuses Play's rules and the contract, never taste

*Chosen:* the check refuses a format, a size, an aspect beyond 2:1/1:2, a count below the slot's floor, a manifest that
disagrees in either direction, a missing or mis-sized thumbnail, and a mis-sized brand image.

*Alternatives eliminated:*

- **A visual review by a model inside the gate.** A judgement of "does this sell the app" is not reproducible, and the
  repository's rule is that a gate reads what it can measure.
- **Nothing but file presence.** That is what the tree has today, and it is why two measured traps (2.22:1 and 1080x600)
  could reach a store listing unnoticed.

The judgement about *content* stays human and is recorded in the README's one sentence per state.

### D7 — The brand images are composed from the shipped artwork

*Chosen:* `tools/store/make-brand.sh` renders the adaptive icon's own background colour (`#1A73E8`) and foreground path
as SVG and rasterises at 512x512; the feature graphic is that mark plus the app's name at 1024x500.

*Alternatives eliminated:*

- **A hand-drawn icon.** The store icon would then be a second, drifting icon.
- **Upscaling `ic_launcher.png` (192x192).** A 2.7x upscale of a raster is visibly soft at Play's slot size, and the
  vector is in the tree.
- **A feature graphic with a tagline.** The listing's prose is generated by `store-listing-rendering`; a sentence typed
  into an image is prose outside that gate.

### D8 — The check runs in CI and the suite, not in the loop's item gate

*Chosen:* the `store` harness in `tools/case-harnesses.json` plus an artifact-hygiene step in CI.

*Alternatives eliminated:*

- **The loop's per-item gate.** A set-wide invariant would redden one item's gate for a frame that item never touched —
  the rule `guidelines/BuildGate.md` §2 states for spec-wide checks.
- **A pre-commit hook.** This repository runs no hooks; CI is where the artifact checks live.

## Threading and lifecycle

None. Every component here is a shell script run to completion by a person or by CI; no Kotlin type, no coroutine, no
lifecycle. The one long-lived process is the emulator, and no script starts or stops it: a script resizes the display and
takes a frame.

## Verification

- `bash tools/store/tests/store-selftest.sh` — 19 cases: every refusal the check can make, each asserted in both
  directions (a defect refused by name, the same fixture without it accepted).
- `bash tools/check-store-assets.sh` on the committed set — the gate's own run, in the change's evidence directory.
- Falsification: one mutation of the production invariant (the wrong-size comparison in `tools/check-store-assets.sh`
  reduced to `if false`) must redden `store#aFrameOfTheWrongSizeIsRefused` and nothing else; restored, the suite is green
  again — both transcripts are in the change's `evidence/`.
- On-device: the frames themselves are the device evidence, and each capture's log (state, size, `WROTE` line) is filed
  under the change's `evidence/`. No frame is committed that a script did not write.
- The car frames are device-gated by the AAOS AVD's profile support: the display is resized to each profile per call, and
  a profile the AVD could not render would leave its slot below the floor — which the check reports, and which no task
  may be marked complete over. Both profiles rendered.

## Open decisions

none
