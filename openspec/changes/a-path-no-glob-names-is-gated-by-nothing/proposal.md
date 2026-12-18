<!-- reconstructed: 2026-12-18 from issue #943, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A path no glob names is gated by nothing: 97 of 13 801 tracked files owe no step, and nothing reports it

## Why

- **Observed** ✗: a delta's steps are derived from the paths it touched, through `LOOP_GATE_SUITES`' `glob|command` pairs and `LOOP_GATE_COMPILED_PATTERNS` (`tools/loop/gate.sh`'s `owe_pairs`). When no glob matches a touched path the gate prints `LOOP-GATE: nothing owed — no path this profile gates changed since <base>` and returns **green with an empty verdict**, so the item closes on a measureme
- **Evidence** ⊨: measured on `c3545cfc` (2026-11-16) — of **13 801 tracked paths, 97 (0.7 %) are named by no glob in either list**: `tools/tests/*` **42** (e.g. `tools/tests/check-dex-gate-graph-selftest.sh`, `tools/tests/check-change-readiness-mutations.json`), `vcpkg-overlays/**` 12, `.pi/skills/**` 6, `tools/bench/*` 4, `licenses/texts/*` 2, `gradle/wrapper/*` 2, and 9 repository-root files (`
- **Consequence** ⊨: the selection rule is only as good as the glob table, and the table has no counterpart to the invariant `tools/check-rule-routes.sh` enforces for documentation ("every named rule is reached by at least one glob"). A rule nobody is told to obey is a red check there; a path nobody is told to measure is a green gate here, and the green is indistinguishable from a measured one.
- **Fix** ➜: one step that compares the tree's file set with the profile's globs and reports every path no glob names, with an explicit allowlist for the files that are deliberately ungated (`.gitignore`, `.gitmodules`, `gradle/wrapper/*`, `licenses/texts/*`, `vcpkg-overlays/**`), each entry carrying its reason. It belongs in `LOOP_GATE_FIRST_STEPS` and not behind a glob: the condition is "the fil
<!-- fingerprint: e7a00120534e918194015a3564874819fd4ed115ebc8bf0de55ad6883dccf623 -->
<!-- tier: a -->

<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=7d280b622f70a254d427a6d943bdd20222f4b0d45843481217eda004636ea189 at=2026-12-16 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 943 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-path-no-glob-names-is-gated-by-nothing`.
