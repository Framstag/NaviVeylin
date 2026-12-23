# Tasks — fix-roundabout-exit-ordinal-records-unbounded

## 1. The red probe and the recorded reason

- [x] 1.1 Take the red probe on the base commit
      `aaa7f92907f481db88c344719c2e4c4aa19ab77c`: run
      `tools/look.sh 'upper bound|unbounded|clamp' --path auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt`
      from the change root and keep the output as `evidence/red-probe-head.log`; verify it reports 0
      matches and exit 1 (the non-defect red case — an absence, not a JUnit case).
- [x] 1.2 Extend the KDoc of `carriesExitNumber` in
      `auto/src/main/java/com/naviveylin/auto/navigation/NavigationTemplateMapper.kt` to record the
      owner's decision of 2026-12-21T15:50:35Z (option (a): unbounded) and its reason: the host API's
      `@IntRange(from = 1)` with no maximum, the glyph fitting any ordinal without clipping, the
      unobservable host rendering, and the size-dependent legibility figure that rejects a two-digit
      clamp. Correct the stale "supplies no icon" sentence to the both-supplied behaviour.
      Verify: the same probe reports matches at the new comment lines
      (`evidence/green-probe.log`), and `git diff --check` reports no whitespace error.
- [x] 1.3 Revert-check: put the base KDoc back (remove the recorded reason), verify the probe returns
      to 0 matches / exit 1, restore the fixed file, verify the probe matches again and `cmp` reports
      the restored file identical to the saved fixed copy — the two runs and the byte check are
      `evidence/revert-check.log`.
- [x] 1.4 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-roundabout-exit-ordinal-records-unbounded --root .`
      from the change root before the archive and fix what it reports.
- [x] 1.5 Classify the delta: this change introduces no spec id (`skip_specs: true`), so
      `tools/feature-list/specs.json` gains no row; verify with
      `bash tools/gen-feature-list.sh --check-classification`.
- [x] 1.6 Run the structural checks the gate's plan selects for this delta from the change root:
      `tools/check-doc-routes.sh`, `tools/check-openspec-hygiene.sh`, and
      `tools/check-case-names.sh`. `check-doc-routes.sh` and `check-case-names.sh` pass;
      `check-openspec-hygiene.sh` reports this change clean but exits 1 on two pre-existing shipped
      specs whose `## Purpose` is still the archive placeholder
      (`openspec/specs/release-dex-requirement/spec.md:5`,
      `openspec/specs/app-memory-budget/spec.md:5`, both present on the base commit and untouched by
      this change) — recorded as base red, not repaired here.
- [x] 1.7 Archive the change with its delta: `openspec archive --yes fix-roundabout-exit-ordinal-records-unbounded`
      → `openspec/changes/archive/2026-12-23-fix-roundabout-exit-ordinal-records-unbounded`.
