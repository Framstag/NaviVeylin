# Tasks — fix-poi-unnamed-label-constant

- [x] 1.1 Take the row's reading on the base commit: copy
      `app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt` as `7fd14f4b` carries it and
      run `bash evidence/sonar-maintainability-probe.sh <that copy>` from the change root; keep its output as
      `evidence/red-probe-head.log` and verify it carries `"measurement":"1"` and `"verdict":"violation"`
      (the red case — a non-defect's count, not a JUnit case).
- [x] 1.2 Declare `private const val UNNAMED_POI_FALLBACK = "(unnamed)"` under the imports of
      `MapCanvasViewModelPoi.kt` (`:28`) and make the three `ifEmpty` fallbacks (`:186`, `:190`, `:215` on the
      base; `:197`, `:201`, `:226` after the declaration) read it; verify the probe prints
      `"measurement":"0"` / `"verdict":"clear"` (`evidence/green-probe.log`) and that the file carries no
      `"(unnamed)"` literal outside the declaration and its comment.
      Named `FALLBACK`, not `LABEL`: `HardcodedStringScanner`'s display-field pattern
      (`buildSrc/src/main/kotlin/com/naviveylin/build/i18n/HardcodedStringScanner.kt:70`) matches an
      identifier ending in `label`, which is what failed the previous round's gate.
- [x] 1.3 Run `./gradlew :app:checkHardcodedStrings` from the change root — the guard that refused the
      previous round's name — and verify `BUILD SUCCESSFUL`.
- [x] 1.4 Revert-check: put one literal back at the `this.name` site, confirm the probe reads
      `"measurement":"1"` again, restore the fixed file, confirm the probe is clear and `cmp` reports the
      file identical to the fixed copy — the two runs and the byte check are `evidence/revert-check.log`.
- [x] 1.5 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-poi-unnamed-label-constant --root .`
      from the change root (before the archive; the directory is now
      `openspec/changes/archive/2026-12-16-fix-poi-unnamed-label-constant`) and fix what it reports —
      `evidence-check: PASS` (C1–C6).
- [x] 1.6 Classify the delta: this change introduces no spec id (`skip_specs: true`), so
      `tools/feature-list/specs.json` gains no row.
- [x] 1.7 Archive the change with its delta: `openspec archive --yes fix-poi-unnamed-label-constant` →
      `openspec/changes/archive/2026-12-16-fix-poi-unnamed-label-constant`.
- [ ] 1.8 Run the project's gate once from the change root — `./tools/loop/gate.sh` — over the archived tree,
      and copy the XMLs it prints into the archived change's `evidence/` and into the item's evidence
      directory.
