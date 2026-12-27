# Tasks — the device probe names the surface it found

Reference: `proposal.md` for the evidence and the surface count, `design.md` for the single fix, and
`guidelines/BacklogTooling.md` section 11 for the property the fix refines.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/fixtures/scenarios/device-surface/issues.json` — the two-item fixture: `#83` a
      `category/car` bug and `#84` a `category/verification` bug, both `status/open-device` and `agent/eligible`.
      Verify: the case below drives it through `GH_STUB_DIR=$(scenario device-surface)`.
- [x] 1.2 `tools/loop/tests/cases/prescreen.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork`: the profile ties `car` to `automotive`, the probe answers
      `surface=phone` for the slot, and the case reads `needs-device` for `#83` and `eligible` for `#84`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork'`
      fails on the base with `loop-selftest: 1 of 1 cases failed` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml` (`tests="1" failures="1"`, `2026-12-27T02:08:17Z`), produced by
      `evidence/device-surface-probe.sh`.

## 2. The surface in the answer

- [x] 2.1 `tools/check-device-attached.sh` — report `surface=automotive|phone|unknown` from
      `ro.build.characteristics`, on the probe's own line beside `serial=` and `kind=`.
      Verify: the probe's line on this host reads `surface=phone`, and the case above reads the token.
- [x] 2.2 `tools/tooling.json` — add `deviceSurfaces.byCategory` (`car → automotive`) with the comment that a
      category absent needs no particular surface and a profile that declares none keeps today's behaviour.
      Verify: `jq -e '.deviceSurfaces.byCategory.car == "automotive"' tools/tooling.json`.
- [x] 2.3 `tools/loop/prescreen.sh` — read the map into `device_surfaces`, keep the `surface=` token in
      `device_probe_surface`, add `device_surface_serves`, and require it in the device branch.
      Verify: `bash -n tools/loop/prescreen.sh`; the case above passes; `prescreen#aDeviceTheProjectAnswersIsWork`
      and `prescreen#aDeviceTheProbeRefusesStaysAVerdict` stay green.

## 3. The revert-check

- [x] 3.1 `tools/loop/tests/loop-mutations.sh` — add `1748.1`, which replaces the surface branch with `if true;`,
      and run it: red through `prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork`, exact restore, green again.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1748.1` — `evidence/mutation-1748.1.log`,
      `RED 1748.1 … a car item the phone's surface does not serve keeps the device verdict: expected 'needs-device',
      got 'eligible'`, `restore 1748.1 … green again`, `restore-failures: 0`.

## 4. Checks before the gate

- [x] 4.1 The gate's own plan names the structural checks this delta owes; run each and repair what it refuses.
      The bound case refused three files the diff grew, so `tools/loop/layout.tsv` raised their bounds —
      `prescreen.sh` to 1288, `tests/cases/prescreen.sh` to 1878, `tests/loop-case-index.sh` to 889 — each with the
      raise in its reason.
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-case-names.sh`, `tools/gen-feature-list.sh --check-classification`,
      `driver#everyCaseDeclaresTheFilesItCanReach` and `driver#noEngineFileExceedsItsBound` — each green, logs kept
      (`tools/check-gate-coverage.sh` is red at the base with `tools/check-device-attached.sh` unnamed and is not
      this change's step).
- [x] 4.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-device-probe-names-the-surface-it-found
      --root .` — no FAIL, and the C2 tallies the markdown quotes are carried by the XMLs in `evidence/`.
      Verify: `evidence/evidence-check.log` — `evidence-check: PASS`, C2 `3 pairs confirmed`.

## 5. Classification and archive

- [x] 5.1 Classification: the delta's only capability id is `agent-issue-loop`, already named in
      `tools/feature-list/specs.json` (`build-tooling`, `userVisible: false`), so this change introduces no unnamed
      id and owes no new line.
      Verify: `tools/gen-feature-list.sh --check-classification` — green, `evidence/check-classification.log`.
- [x] 5.2 Archive the change with its delta, before the gate, so the tree the gate measures and the change a round
      reads are one.
      Verify: `openspec archive fix-the-device-probe-names-the-surface-it-found --yes`.
