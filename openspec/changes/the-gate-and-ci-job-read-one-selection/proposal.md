# Proposal — the gate, a local run and the CI legs read one derived selection

## Why

**Measured 2026-12-31 on the committed tree.** One case debt is derived three times:

- the gate runs `tools/loop/gate.sh`'s selection over the delta;
- a local run uses `tools/loop/tests/loop-selftest.sh --files` or `--group`;
- CI runs five matrix legs (`.github/workflows/build.yml`: `run 1/3`, `run 2/3`, `run 3/3`, `tooling`, `rest`) over
  `--from-git` and `--group`.

`#1762` records one night of four red pushes to `main`: each change had been checked against the cases the agent
remembered, the fast tier skipped `run#theWorkerPromptFitsItsBudget`, and the CI job's selection found the rest —
a missing `layout.tsv` row, an invented order cell, a chunk over 1 200 lines, a prompt byte bound. The full suite costs
about 6,900 s against the gate's 3,000 s bound (`the-gate-owes-the-fast-tier-and-ci-the-slow-one`), and the hand
`# files:` debt is wrong on 188 of 222 traced `run#` cases (`#1779`).

The selections are not wrong because anyone chose differently; they are three derivations of one debt, and nothing
compares them.

## What Changes

- **One selection mechanism** in `tools/loop/tests/loop-selftest.sh`: a delta, a tier and a shard are filters over one
  derived debt. The gate, a local run and the CI legs call the same resolver; CI runs `--from-git <base>` over the
  same rules the gate applies.
- **The tier is a filter, not a separate list**: the gate runs the fast tier and its summary names the slow cases it
  did not run; CI runs the slow tier (`the-gate-owes-the-fast-tier-and-ci-the-slow-one` owns the configuration
  keys). A shard cuts the one selection round-robin (`--shard`, already in the suite) and prints its share.
- **A selection comparison case**: for a given delta the gate's resolved set and each CI leg's resolved set are
  compared; a case the local/gate selection omits that CI would run is named as a failure, not a silent skip.
- **Scope**: `tools/loop/tests/loop-selftest.sh`, `tools/loop/gate.sh`'s suite invocation, `.github/workflows/build.yml`
  if a leg's arguments change, `tools/loop/tests/cases/driver.sh`, `tools/loop/layout.tsv` restatements, and the
  guideline paragraphs (`guidelines/BuildGate.md` §2a, `guidelines/Backlog.recipes.md` §7c). No app code, no
  dependency, no device.
- **Additive to the suite's CLI, narrow to the CI job arguments**: case names, exit codes and existing flags stay.
  Rollback: revert the commit; the separate derivations return.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

- `agent-issue-loop`: one ADDED requirement — the gate, a local run and the CI legs select cases by one derived
  mechanism for the same delta.

## Impact

- `tools/loop/tests/loop-selftest.sh` — one resolver for delta/tier/shard; summary names every omitted tier and shard.
- `tools/loop/gate.sh`, `.github/workflows/build.yml` — call the one resolver; gate fast tier, CI slow tier.
- `tools/loop/tests/cases/driver.sh`, `loop-mutations.sh` — the comparison case, the summary cases and their records.
- `guidelines/BuildGate.md` §2a, `guidelines/Backlog.recipes.md` §7c — the selection rule.
- Related: `#1762` (the defect), `the-gate-owes-the-fast-tier-and-ci-the-slow-one`, `the-loop-cases-move-to-the-unit-side`,
  `the-mutation-pass-runs-its-reds-in-parallel`.
- Gate: `tools/loop/tests/loop-selftest.sh --group driver` while iterating, full suite once. No Gradle build and no
  device check are owed.

surface: 1 suite resolver, 1 gate invocation, 5 CI matrix legs and 784 cases; counted with
`bash tools/loop/tests/loop-selftest.sh --list | wc -l` and `grep -n 'leg:' .github/workflows/build.yml | wc -l`
