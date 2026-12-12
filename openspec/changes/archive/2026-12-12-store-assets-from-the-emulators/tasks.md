# Tasks — the store set is captured, committed and checked

## 1. The slot table and the shared writer

- [x] 1.1 `tools/store/slots.tsv` declares the five slots (`phone-portrait` 1080x1920, `tablet-7` and `tablet-10`
      1440x2560, `aaos-portrait` 800x1280, `aaos-landscape` 1024x768) with each slot's Play floor. Verification:
      `store#theAaosSlotsAreTheTwoProfilesGoogleNames` reads the two `aaos-` rows.
- [x] 1.2 `tools/store/lib.sh` reads that row, sizes the display for it (`wm size` plus a density derived from the
      width), writes a frame as JPEG q92 after reading the size back from the bytes, and rebuilds `store/manifest.json`
      and the 400 px thumbnails in the same pass. Verification: `store#aFrameInsidePlaysBoundsPasses` and
      `store#aSlotAtItsMinimumPasses` accept what the writer produced; `store#aFrameTheManifestDoesNotNameIsRefused`
      refuses a frame it did not name.

## 2. The two capture front ends

- [x] 2.1 `tools/store/capture-phone.sh` with `tools/store/states-phone.txt`: one state per invocation (`01-map`,
      `02-search`, `03-route-panel`, `04-route`, `05-navigation`), each starting from `app_reset` on the map screen and
      every tap resolved from a fresh dump; `--tablet` files the same frame under both tablet slots. Verification:
      `WROTE store/phone/<state>.jpg` per invocation, and a state name the list does not declare is refused before adb
      is touched (`store#anUndeclaredStateNameIsRefused`).
- [x] 2.2 `tools/store/capture-auto.sh` with `tools/store/states-auto.txt`: the car states at the two profiles Google
      names, driven by OCR of the frame just taken and confirmed from `Diag/SESSION`, because the car host's templates
      are a `SurfaceView` and a dump is empty. Verification: `WROTE store/aaos-portrait/<state>.jpg` and the same at
      1024x768, with the session line quoted in the evidence.
- [x] 2.3 No script uninstalls the app, clears its data or wipes the device. Verification:
      `store#noCaptureScriptClearsAppData` reads every `tools/store/*.sh` for those commands after stripping comments.

## 3. The brand images

- [x] 3.1 `tools/store/make-brand.sh` composes `store/icon-512.png` (512x512) and `store/feature-graphic.png`
      (1024x500) from the adaptive icon's own `#1A73E8` background and its foreground path, so no second icon artwork
      exists. Verification: `identify` reports the two sizes, and the check refuses a wrong one
      (`store#anIconThatIsNot512IsRefused`, `store#aFeatureGraphicOfAnotherSizeIsRefused`).

## 4. The gate

- [x] 4.1 `tools/check-store-assets.sh` refuses a non-JPEG, a wrong size, an aspect beyond 2:1/1:2, a slot below its
      floor, a manifest that disagrees in either direction, a missing or mis-width thumbnail and a mis-sized brand image,
      and prints one verdict line (`STORE-ASSETS: ok|refused …`). Verification: the 11 refusal scenarios of
      `openspec/changes/store-assets-from-the-emulators/specs/store-assets/spec.md` are each a case below.
- [x] 4.2 `tools/store/tests/store-selftest.sh` declares 19 cases and builds its fixture with the production writer, so
      the accepted fixture is a set the real path leaves behind. Verification: `bash tools/store/tests/store-selftest.sh`
      — `19 of 19 cases passed`.
- [x] 4.3 `tools/case-harnesses.json` gains the `store` row (`command` → `bash tools/store/tests/store-selftest.sh
      --list`, group `store`), so every `**Case**:` line of the delta resolves to one harness. Verification:
      `bash tools/check-case-names.sh` reports `CASE-NAMES: ok` with the store group counted.

## 5. The committed set

- [x] 5.1 The phone frames: five states at 1080x1920 in `store/phone/`, each written by `capture-phone.sh` against the
      provisioned AVD (basemap plus North Rhine-Westphalia, fix in Bochum). Verification: the capture log's `WROTE`
      lines and `identify` reporting 1080x1920 for each file.
- [x] 5.2 The tablet frames: the same five states at 1440x2560, filed under both `store/tablet-7/` and
      `store/tablet-10/`. Verification: `ls store/tablet-7 store/tablet-10` names the same five files, and the check's
      per-slot count passes for both rows.
- [x] 5.3 The AAOS frames: three states at 800x1280 portrait and the same three at 1024x768 landscape, captured from the
      AAOS AVD at each profile with the display resized per call. Verification: `capture-auto.sh --orientation portrait
      --all` and `--orientation landscape --all` printed `WROTE` for each state, and `tools/check-store-assets.sh` passes
      both AAOS slots' floors. The AVD's own locale was set to `en-US` through Settings → Languages before the frames, so
      the car frames and the phone frames carry one language; the two frames' session lines are in `evidence/`.
- [x] 5.4 `store/manifest.json` and `docs/store/*.png` are the derived pair for those frames. Verification:
      `tools/check-store-assets.sh` → `STORE-ASSETS: ok` over the committed set, with its line quoted in `evidence/`.

## 6. The documents

- [x] 6.1 `guidelines/FeatureList.md` gains §10 "Store images": the frame is a capture of a state, never a hand edit; the
      slot table is the one declaration; the manifest is derived. Verification: `tools/check-doc-routes.sh` and
      `tools/check-rule-routes.sh` report their verdicts, and §10 names the case that enforces each rule.
- [x] 6.2 `README.md` gains the section that shows the set (the 400 px thumbnails) and names the two commands that
      re-shoot one state. Verification: every image link in the section resolves to a committed file.
- [x] 6.3 `AGENTS.md`'s documentation map routes "store images, the icon, the feature graphic or a Play screenshot slot"
      to `FeatureList.md` §10. Verification: `tools/check-doc-routes.sh` ok.
- [x] 6.4 The capability spec `openspec/specs/store-assets/spec.md` is created by this change's delta. Verification:
      `openspec validate store-assets-from-the-emulators --strict` reports valid.

## 7. Falsification and the gate

- [x] 7.1 Revert-check: the wrong-size comparison in `tools/check-store-assets.sh` is mutated to `if false`, so
      `store#aFrameOfTheWrongSizeIsRefused` reddens (`names the size: … not in: frame-too-tall …`, one case failed) and
      nothing else changes; restored, `bash tools/store/tests/store-selftest.sh` is 19 of 19 green. Verification: both
      transcripts in `evidence/revert-check-red.log` and `evidence/revert-check-green.log`.
- [x] 7.2 No compiled file is touched, so the scope rule (`guidelines/Build.md` §2) applies: the structural checks are
      `openspec validate … --strict`, `bash tools/check-change-readiness.sh openspec/changes/store-assets-from-the-emulators`,
      `bash tools/check-case-names.sh`, `bash tools/check-doc-routes.sh`, `bash tools/check-portability.sh` and the
      store suite. No Gradle build is owed and none is claimed.
