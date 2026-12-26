# Tasks — a path no glob names is gated by nothing

Reference: `proposal.md` for the Phase A evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7c for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/gate.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `gate#aPathNoGlobNamesIsRedNotGreen`, the `fixture_conf` helper for throwaway fixtures, and the case's dispatch
      arm. The case asserts the gate's plan owes `bash tools/check-gate-coverage.sh` for a delta touching an unnamed
      path and is not `nothing owed`; the census prints an unnamed path and exits 1; a reasoned allowlist row passes
      with `allowlisted=1 unnamed=0`; a row with no reason or no path and an absent allowlist are refused with exit 2.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'gate#aPathNoGlobNamesIsRedNotGreen'` fails on the base
      with `a path no glob names owes the census that names it: LOOP-GATE: nothing owed ...` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T02:47:24Z`).

## 2. The census and the profile

- [x] 2.1 `tools/check-gate-coverage.sh` — read the profile's three gate lists literally (never execute the profile),
      read `tools/gate-coverage-allow.txt`, match with the gate's own glob rule, refuse an absent allowlist and a row
      with no reason or no path (exit 2), print every unnamed tracked path and count (exit 1 when any).
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'gate#aPathNoGlobNamesIsRedNotGreen'` passes.
- [x] 2.2 `tools/gate-coverage-allow.txt` — family rows for the trees no step measures and exact reasoned rows for the
      repository root and `tools/` paths no glob names.
      Verify: `bash tools/check-gate-coverage.sh` prints `LOOP-GATE-COVERAGE: tracked=17640 named=17460 allowlisted=180
      unnamed=0` and exits 0 on this tree after the profile pairs are added — `evidence/census-final.txt`; with an
      empty allowlist it prints 180 unnamed paths and exits 1 — `evidence/census-empty-allow.txt`.
- [x] 2.3 `tools/loop/loop.conf` — add `*|bash tools/check-gate-coverage.sh` to `LOOP_GATE_FIRST_STEPS` and
      `tools/check-gate-coverage.sh|bash tools/check-gate-coverage.sh` plus
      `tools/gate-coverage-allow.txt|bash tools/check-gate-coverage.sh` to `LOOP_GATE_SUITES`.
      Verify: `bash tools/loop/gate.sh --plan --base 220f852b7f8ea8d55a06ba5c840f15f0edeb7872` on a delta touching
      only a tracked unnamed path names `bash tools/check-gate-coverage.sh` and never `nothing owed`.
- [x] 2.4 `tools/loop/tests/loop-mutations.sh` — record 54.12 removes the `*` census pair from
      `LOOP_GATE_FIRST_STEPS` so the named case must notice.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 54.12` is red when mutated and green after restore —
      `evidence/mutation-54-12.log`.
- [x] 2.5 `tools/loop/layout.tsv` — restate the bound of `tests/cases/gate.sh` for the added case and helper.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` passes.

## 3. Documents and evidence

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7c states the rule; the change's delta carries the requirement and
      its scenarios in `specs/agent-issue-loop/spec.md`.
      Verify: `openspec validate a-path-no-glob-names-is-gated-by-nothing --strict` passes.
- [x] 3.2 No compiled file changes: the structural checks selected by the gate's plan and the shell suite stand in for
      the build gate; `bash tools/loop/evidence-check.sh
      openspec/changes/a-path-no-glob-names-is-gated-by-nothing --root .` passes — `evidence/evidence-check.log`, and
      the selected structural checks pass in `evidence/structural-checks.log`.
- [x] 3.3 Archive the change and run `./tools/loop/gate.sh` once; copy the gate XMLs and the gate line into
      `evidence/`.
