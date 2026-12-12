# Proposal — the store set is captured, committed and checked

- LOOP-ROUTE: guidelines/FeatureList.md §10 "Store images"; `guidelines/BuildNative.recipes.md` §10a (the AAOS AVD and
  the car UI's reachability), `.pi/skills/device-check` (dump-then-tap), `.pi/skills/provision-phone-emulator` (the AVD
  keeps its maps).

## Why

Google Play will not publish a listing without a 512x512 icon and a 1024x500 feature graphic, and cannot promote one
without screenshots — and this tree holds none of them. There is no `store/` directory, the only icon source is
`ic_launcher.png` at 192x192 over a vector, there is no recipe for either AAOS profile Google names, and nothing reads
the images that would exist. The item that opened this work (#879) measured the two traps that make a hand capture
unpublishable: the provisioned phone AVD is 1080x2400, which is 2.22:1 against Play's 2:1 ceiling, and the car AVD this
repository drives is 1080x600, which is neither of the two AAOS profiles.

Owner decisions are recorded on the item and are the contract this change implements: 4 phone frames at 1080x1920, 4
tablet frames at 1440x2560 filed under both the 7-inch and the 10-inch slot, 3 landscape frames at 1024x768 and 3
portrait at 800x1280, `store/<slot>/` as JPEG q92 with `store/manifest.json` as the contract the gate checks, 400 px
thumbnails under `docs/store/`, and one subcommand per state so a bad frame costs one state and never the AVD boot or the
map download.

Surface, counted before the plan — `./tools/look.sh 'slots\.tsv|capture-phone|capture-auto|check-store-assets|make-brand'
--files` names no live file: the whole store path is new. The change therefore states its own file list instead of
counting an existing one.

## What Changes

1. `tools/store/slots.tsv` — the slot table, the one place a slot's directory, pixel size and minimum count is written.
2. `tools/store/lib.sh` — the shared half: slot lookup, device sizing, the frame writer (JPEG q92, size read back from
   the bytes), the derived `store/manifest.json` and the 400 px thumbnails.
3. `tools/store/capture-phone.sh` + `tools/store/states-phone.txt` — one state per invocation: `01-map`, `02-search`,
   `03-route-panel`, `04-route`, `05-navigation`; `--tablet` photographs the same states at 1440x2560 and files each
   frame under both tablet slots.
4. `tools/store/capture-auto.sh` + `tools/store/states-auto.txt` — the AAOS states, driven by OCR of the frame just
   taken (the car host draws into a `SurfaceView`, so a dump is empty) at the two profiles Google names.
5. `tools/store/make-brand.sh` — composes `store/icon-512.png` and `store/feature-graphic.png` from the adaptive icon's
   own background colour and foreground path, so the store icon cannot drift from the installed one.
6. `tools/check-store-assets.sh` — the gate: format, size, Play's bounds, the manifest in both directions, the per-slot
   minimum, the thumbnails, the brand images.
7. `tools/store/tests/store-selftest.sh` — 19 cases, one per refusal path plus the two capture refusals, declared to
   `tools/case-harnesses.json` as the `store` harness.
8. The committed set itself: `store/<slot>/*.jpg`, `store/manifest.json`, `docs/store/*.png`, `store/icon-512.png`,
   `store/feature-graphic.png`.
9. `openspec/specs/store-assets/spec.md` — the new capability; `guidelines/FeatureList.md` §10; a README section; the
   `AGENTS.md` documentation-map row for §10.

## Surface

surface: `./tools/look.sh 'slots\.tsv|capture-phone|capture-auto|check-store-assets|make-brand' --files` — before this
change the pattern names no live file (0 files outside the change directory); after it, 7 files under `tools/`.

## Impact

- Capability: new `store-assets` (9 requirements, 19 scenarios). No shipped capability is modified: the listing *text* is
  `store-listing-rendering` and is untouched.
- Modules: none. No APK change, no resource change, no native change, no new dependency — the two variants are
  photographed, not modified. Additive.
- Gate: `tools/check-store-assets.sh` runs in the suite and in CI's artifact-hygiene step beside `openspec doctor` and
  `check-case-names.sh`, not in the loop's per-item gate (a set-wide invariant must not redden one item's gate).
- Rollback: delete `store/`, `docs/store/`, `tools/store/`, `tools/check-store-assets.sh` and the `store` harness row.
  Nothing else reads them.
- Guidelines: `guidelines/FeatureList.md` gains §10 (the rule that a frame is a capture of a state, never a hand edit),
  and `AGENTS.md`'s documentation map routes "store images" there.
- Risks: a committed frame can age — a screen that changes leaves a stale screenshot. The risk is answered by the state
  table (a state is re-shootable in one command) and by the manifest digest, not by re-capturing everything.
