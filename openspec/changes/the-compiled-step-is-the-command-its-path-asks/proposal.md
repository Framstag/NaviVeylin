<!-- reconstructed: 2026-12-18 from issue #945, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The compiled step is one command for the whole repository: 423 s of every engine gate, asking all flavours whether or not the delta touched them

## Why

- **Observed** ✗: `LOOP_GATE_COMPILED_CMD` is one profile value — `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache` — run whole whenever any path matches `LOOP_GATE_COMPILED_PATTERNS`, so a delta that touches one source set pays the build of every flavour, and pays it again on every gate round. The step is the second-largest in the profile and the largest one that is not the loop's own
- **Evidence** ⊨: measured 2026-11-16 on `c3545cfc` — 423 s in the base-red, and 515 s, 567 s, 663 s and 1 800 s (its bound, overrun) in the item gates of run `2026-11-15T19:32:41Z` (`grep -o 'gradlew test[^,]*' .pi/issue-loop/runs/2026-11-15T19:32:41Z.json`). `tools/loop/gate.sh:99` reads one command and `owed_pairs` treats it as one step, so the granularity of the whole gate stops at "compiled o
- **Consequence** ⊨: 24 % of the pre-flight (423 of 1 772 s) and up to half of an engine item's gate is spent on build tasks the delta cannot have changed. Two levers sit in different owners: the **flavour** question is the profile's (`LOOP_GATE_COMPILED_CMD`, which today cannot say ":app:testMobileDebugUnitTest only when the delta touched app/src/main"), and the **configuration** question is the 
- **Fix** ➜: settle both by measurement, in this order — (1) enable the configuration cache and record one gate's compiled step before and after; (2) if the flavour scoping is worth its complexity, let the profile carry a per-pattern command the way `LOOP_GATE_SUITES` carries `glob|command`, so a delta in one source set asks one flavour's task. **Do not** remove `--no-build-cache`: that flag is wh
<!-- fingerprint: b7103ce01fb8c0151763afe176fb2533611c3dde47c44cbfd45d568f115b717a -->
<!-- tier: a -->

<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=04e8088d51331cf9536ba640207eca4ad7a5cd5bc534d6a1b113323755741d82 at=2026-12-17 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 945 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-compiled-step-is-the-command-its-path-asks`.
