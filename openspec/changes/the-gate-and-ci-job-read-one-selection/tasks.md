# Tasks — one debt, one resolver, three callers

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate: `tools/loop/tests/loop-selftest.sh`
(`--group driver` while iterating, the full suite once). No Gradle build and no device check are owed
(`guidelines/Build.md` §2, the scope block).

## 1. One resolver

- [ ] 1.1 `tools/loop/tests/loop-selftest.sh` — one code path resolves delta + tier + shard over the declared debt;
  the fast tier prints the slow cases it skipped and a shard prints its share.
  Satisfies `The gate, a local run and the CI legs select by one derived mechanism`.
  Verify: `--files tools/loop/gate-arm.sh --list --tier fast` prints the skip line naming a slow case.
- [ ] 1.2 `tools/loop/gate.sh` — call the one resolver with the item delta and the gate's tier; keep the step lines.
  Verify: `bash tools/loop/tests/loop-selftest.sh --group driver` green; a fixture delta through `gate.sh` names the
  same set as the direct suite call.
- [ ] 1.3 `.github/workflows/build.yml` — the five matrix legs call the same resolver with their group/shard
  arguments; the matrix stays the one declaration of legs.
  Verify: a fixture leg invocation prints the shard and its share.

## 2. Cases and records

- [ ] 2.1 `tools/loop/tests/cases/driver.sh`, `loop-case-index.sh` — `driver#theGateAndTheCiLegSelectTheSameSet`,
  `driver#theFastTierNamesTheSlowCasesItSkipped`, `driver#aShardLegNamesItsShare`,
  `driver#anEmptyDeltaIsStatedWhenTheCallerAllowsIt`.
  Verify: `bash tools/loop/tests/loop-selftest.sh --group driver` green.
- [ ] 2.2 `tools/loop/tests/loop-mutations.sh` — one record that drops a group from the CI leg's arguments and
  requires `driver#theGateAndTheCiLegSelectTheSameSet` to fail. Revert-check: apply, confirm the case fails for the
  right reason, restore, rerun green (`--only <id>`).

## 3. Close the change

- [ ] 3.1 `guidelines/BuildGate.md` §2a and `guidelines/Backlog.recipes.md` §7c — state the one-resolver rule and the
  tier/shard filters. Verify: `bash tools/check-doc-routes.sh`.
- [ ] 3.2 `tools/loop/layout.tsv` — restate bounds for the files this change grows.
  Verify: the layout comparator cases green.
- [ ] 3.3 Run the full loop suite once; record the selection's projected and actual cost in evidence; name the
  exclusions (Gradle build and device check not owed).
  Verify: `bash tools/loop/tests/loop-selftest.sh` green.
