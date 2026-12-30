# Gate red attribution — the two failing steps this change does not own

Gate line (run once, 2026-12-30, carried from the gate child):

    tests=67 failures=0 errors=2 (...) — failing: bash tools/check-gate-coverage.sh tools/check-glossary.sh

Both errors are base-red cases outside the paths this change edits
(`git diff --name-only ca8870e2ee68a2b2d8274e7d879b6ef47e9c879f..HEAD` = `guidelines/Glossary.md`,
the change directory, `openspec/specs/domain-vocabulary/spec.md`, `tools/check-glossary.sh`,
`tools/glossary/GLOSSARY.md`, `tools/glossary/mapsource.json`,
`tools/tests/check-glossary-selftest.sh` — 20 paths, no overlap with either failure below).
Waived clause: `LOOP-GATE-WAIVED`.

## 1. `bash tools/check-gate-coverage.sh` — `unnamed=22`, all 22 at base

- Gate tally: `LOOP-GATE-COVERAGE: tracked=19614 named=19412 allowlisted=180 unnamed=22`.
- The 22 unnamed files are listed in `structural-checks-rebased.log` (copied here): dotfiles
  `.one-case.out` … `.shard3-passed.txt` and `tools/check-device-attached.sh`,
  `tools/check-gate-coverage.sh`, `tools/check-store-metadata.sh`, `tools/gate-coverage-allow.txt`,
  `tools/gen-layout-table.sh`, `tools/store/link-play-graphics.sh`,
  `tools/store/publish-automotive-screenshots.sh`.
- **Red before this work:** every one of the 22 verified present at the run's base with
  `git cat-file -e ca8870e2ee68a2b2d8274e7d879b6ef47e9c879f:<file>` → `AT-BASE` for all 22.
  The change neither adds, removes, renames, names nor allowlists any of them (zero overlap with
  the 20 diff paths above; `tools/gate-coverage-allow.txt` unchanged), so `unnamed > 0` and the
  step's exit 1 held at base exactly as at the gate.
- **Red after:** the gate's own tally above, identical numbers.

## 2. `tools/check-glossary.sh` — sole refusal `misplaced-term destination#entity` (issue #1620)

- Gate/gate-child output: `check-glossary: misplaced-term destination#entity .../core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt:40`.
- **Red before this work:** `baseline-check-glossary.json` (copied here from
  `scratch/baseline.json`, mtime `2026-12-29 23:16:23 +0100`) records the identical refusal — it
  predates `red-on-HEAD.log` (`2026-12-29 23:21`, the red-before-fix proof) and the fix commit
  `59b84b010` (`2026-12-30T05:25:48+01:00`), i.e. it was taken on the unfixed tree.
- **Not this change's paths:** `git diff ca8870e2..HEAD -- core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt`
  is 0 bytes; the change's edit to `tools/check-glossary.sh` prunes `$root/$r/cpp` from the census
  find only (task 2.1), and the refusal's subject — a term declared in a `platform` package — reads
  main-source Kotlin files that the prune does not touch. The change's own delta is
  `installation#entity` (task 2.2), a different term.
- **Red after:** `check-glossary-no-phantom.log` (post-fix, in this directory) shows the same sole
  refusal, `hard:1`, `EXIT:1`, and the gate's tally is that same single refusal.
