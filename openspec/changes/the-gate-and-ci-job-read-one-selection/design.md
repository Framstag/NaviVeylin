# Design — one debt, one resolver, three callers

## Context

The suite already has `--files`, `--from-git`, `--group`, `--tier`, `--shard` and a cost table. CI calls it per group
from the matrix legs; the gate builds its own selection; an agent types `--files` or `--case`. The debt comes from
`# files:` declarations the sibling change `the-case-has-one-declaration` moves to the phase trace. Constraints:

- The suite's CLI, case names, exit codes and summary lines stay compatible.
- CI's matrix legs stay parallel; the gate stays inside its step bound.
- A selection that names no case stays a refusal unless `--allow-empty` says the caller expects emptiness.

## Goals / Non-Goals

**Goals:** a delta + tier + shard resolves once; the gate and CI call the same resolver; a divergence is named.

**Non-Goals:** moving decisions to the Java unit side (`the-loop-cases-move-to-the-unit-side`); the tier's default
values (`the-gate-owes-the-fast-tier-and-ci-the-slow-one`); parallelising the mutation pass
(`the-mutation-pass-runs-its-reds-in-parallel`).

## Decisions

### D1 — One resolver inside `loop-selftest.sh`, called by every caller

Alternatives:

- **A separate shared script both wrappers call** (rejected): the suite is already the owner of selection flags and the
  second path is another place the derivation can differ.
- **Keep the gate's own selection and add a comparator** (rejected): the comparator only reports a disagreement after
  the two derivations exist; the defect is the two derivations.

Chosen: one resolver in the suite over delta, tier, shard; the gate passes its delta and tier; CI passes its delta and
group/shard.

### D2 — Tier and shard are filters, not separate lists

Alternatives:

- **One case list per tier** (rejected): two lists to maintain, and adding a slow case would have to be remembered in
  both.
- **CI runs only what the gate skipped** (rejected): the gate's fast tier must not define CI's slow tier, or the slow
  tier becomes "everything the fast tier did not pick", which hides a case added to neither.

Chosen: the tier is a predicate over the one selection (`LOOP_CASE_SLOW_GROUPS`), the shard is round-robin over it;
both print what they excluded.

### D3 — A comparison case pins the agreement

Alternatives:

- **Rely on CI being green** (rejected): a divergence is only observable after a push, which is what `#1762` cost.
- **Make CI call the gate command** (rejected): the gate is the item's gate; CI has separate jobs and shards.

Chosen: `driver#theGateAndTheCiLegSelectTheSameSet` runs both call paths for one fixture delta and compares the sets.

## Risks / Trade-offs

- **The gate's fast tier omits a case whose file changed** → the fast tier's skip line names the case; CI's slow tier
  still runs it; the comparison case proves a slow case is named, never silently dropped.
- **CI's matrix job definitions are YAML strings** → a driver case reads `.github/workflows/build.yml` and checks the
  legs still call the resolver with the named groups/shard; the matrix stays the one declaration of legs.
- **The cost table becomes stale for re-cut selections** → existing digest-keyed re-measure covers it; the change
  records the new selection's projected cost.

## Migration Plan

1. Add the resolver and the summary lines; keep the old code paths until the gate and CI call them.
2. Switch the gate and the CI legs; add the comparison case.
3. Update `guidelines/BuildGate.md` §2a and `guidelines/Backlog.recipes.md` §7c.

Rollback: revert the commit; the separate derivations return.

## Verification

- `driver#theGateAndTheCiLegSelectTheSameSet`, `driver#theFastTierNamesTheSlowCasesItSkipped`,
  `driver#aShardLegNamesItsShare`, `driver#anEmptyDeltaIsStatedWhenTheCallerAllowsIt`.
- One mutation record: make the CI leg's argument drop a group and require the comparison case to fail; restore.
- No visual requirement and no device surface; no Gradle-compiled target changes.

## Open decisions

none
