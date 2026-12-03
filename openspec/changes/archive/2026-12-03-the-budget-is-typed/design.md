## Context

`cmd_next` in `tools/loop/state.sh` is the one place a run asks whether it may start another item. Before this
change its answer came from two `jq` invocations, a `read -r` over tab-separated output, three arithmetic comparisons
and two `printf`s — five conditions spread over four constructs, with the sentences interleaved.

The core already holds two verbs of the same shape (`bounds`, `agent-command`), each with the rule that a phase pays
one JVM start and not one per value (design D2, `loop-protocol-core-in-java`), and each with one case that fails on the
old code.

## Decision 1 — one verb, five conditions, the shell's order

The verb answers `{decision, reason, item, resumeAt}`. The conditions are evaluated in the order `cmd_next` evaluated
them, because the *first* condition to fire is the sentence a person reads: a run at its item cap says so even if its
deadline has also passed. Changing that order would change what a run reports, which is not this change's business.

`resumeAt` is new output rather than a moved one: the deadline stop knows the instant it is measured against and
`cmd_next` printed it inside the sentence only. It is a field so a caller can act on it without parsing prose.

## Decision 2 — `--now` is a test seam, not a run's argument

A case cannot wait for a deadline, and a case that reads the host clock is a case that fails on a slow machine. The
verb takes `--now <epoch>`; a run passes nothing and the verb reads `System.currentTimeMillis()`, exactly as the
filter's `now` did.

## Decision 3 — the quota probe stays in the shell

The provider's balance is a project's own command (`LOOP_QUOTA_CMD`), and the run owns only *when* it is asked. The
verb never runs it: it answers `continue`, and `cmd_next` asks the probe after. A verb that shelled out to a project's
command would be a second place the engine runs code it does not own.

## Decision 4 — the floor arithmetic moves whole

The floor is the cheapest finished item's wall time times the spread the measurements show (1.5), rounded up to the
whole minute, or the configured minimum for a run with no measurement (issues #206, #674, design D5). It moves from
a second `jq` filter into the verb with the same figures and the same two sentences, because a floor derived twice is
the defect this change exists to remove.

## Risks

- **A stop that no longer fires** would let a run overspend. The five shipped stop cases assert each sentence and each
  exit; `state#floorIsDerivedFromTheFinishedItemsWallTimes` and `state#aBlockAtTheRunsBoundIsNoRefusal` are the two
  that a wrong floor or a wrong streak reddens, and both now exercise the core.
- **A JVM start on a hot path**: `next` runs once per item, not per turn.
