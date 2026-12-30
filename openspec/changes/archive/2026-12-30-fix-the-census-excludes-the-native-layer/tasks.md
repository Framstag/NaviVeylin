# Tasks — the census excludes the native layer

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Glossary.md` §1 for the paragraph that owns the census scope. No Gradle build is owed — no
compiled file changes (`guidelines/Build.md` §2), the structural checks the gate's plan names stand in.

## 1. The red case, before the fix

- [x] 1.1 `tools/tests/check-glossary-selftest.sh` — add `glossary#theNativeLayerIsOutsideTheCensus`: a
      fixture declaring `installation#entity` with `type=Installation` and a `NativeInstallation` type under
      `app/src/main/cpp`, asserting the row is refused as `phantom`. *(spec: domain-vocabulary, "The census
      reads the three main source sets")*
      Verify: `bash tools/tests/check-glossary-selftest.sh --case glossary#theNativeLayerIsOutsideTheCensus`
      fails on the base with `check-glossary: green rows=1 anchored=1 kinds=entity files=2` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`tests="1" failures="1"`,
      `2026-12-29T22:21:24Z`).

## 2. The census scope

- [x] 2.1 `tools/check-glossary.sh` — prune `$root/$r/cpp` in the census find so the native layer is not
      scanned, and state the exclusion in the `--census` comment.
      Verify: the new case passes and the whole self-test stays green — `evidence/green-after-fix.log`,
      `evidence/green-after-fix.xml` (`tests="27" failures="0"`).
- [x] 2.2 `tools/glossary/mapsource.json` — re-declare `installation#entity` from `type=Installation` onto
      the main-source type word `Install`; regenerate `tools/glossary/GLOSSARY.md` with
      `tools/gen-glossary.sh`.
      Verify: `bash tools/gen-glossary.sh --check` prints `green current=40 skeletons=0`; `bash
      tools/check-glossary.sh --json` prints no `phantom` row (the pre-existing base-red `destination#entity`
      `misplaced-term`, issue #1620, remains and is unchanged) — `evidence/check-glossary-no-phantom.log`.
- [x] 2.3 Revert-check: removing the `cpp` prune from `tools/check-glossary.sh` makes
      `glossary#theNativeLayerIsOutsideTheCensus` fail again with the same `files=2` message; restore, then
      green — `evidence/revert-check.log`.

## 3. The guideline and the delta

- [x] 3.1 `guidelines/Glossary.md` §1 — state that the three roots are the whole census and that
      `app/src/main/cpp` and the test source sets are not read (issue #1634).
      Verify: `bash tools/look.sh 'app/src/main/cpp' --path guidelines/Glossary.md` finds the paragraph; the
      structural checks the gate's plan names pass — `evidence/structural-checks.log`.
- [x] 3.2 `openspec/changes/fix-the-census-excludes-the-native-layer/specs/domain-vocabulary/spec.md` — the
      ADDED requirement names the scenario `glossary#theNativeLayerIsOutsideTheCensus`.
      Verify: `openspec validate fix-the-census-excludes-the-native-layer --strict` passes, and
      `bash tools/gen-feature-list.sh --check-classification` reports `unclassified: 0` —
      `evidence/classification.log`.

## 4. Evidence and archive

- [x] 4.1 Copy the cited XMLs into `evidence/` and into the item's evidence directory, then run `bash
      tools/loop/evidence-check.sh openspec/changes/fix-the-census-excludes-the-native-layer --root .` —
      `evidence/evidence-check.log`.
- [x] 4.2 Archive the change with `openspec archive fix-the-census-excludes-the-native-layer --yes` before
      running the gate.
