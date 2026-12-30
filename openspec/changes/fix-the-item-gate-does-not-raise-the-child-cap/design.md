# Design

## The decision

`child_cap <role>` answers `LOOP_CHILD_MAX_SECONDS` (the floor every child shares) and lets a **role's own
key** raise it: `LOOP_CHILD_MAX_SECONDS_<ROLE>`, read through `loop_core bounds --prefix … --role …` exactly
as `child_turn_bound` and `child_context_bound` read theirs (issue #1132 — the key, the value and whether the
recorded key fired are one answer, so two readers cannot drift).

Three consequences, each deliberate:

1. **No global max()**. The item's gate can no longer raise the ceiling of every phase. A worker that polls
   its own gate now ends at 45 minutes, so a stall costs a fraction of an item rather than two hours.
2. **The gate phase keeps its longer bound** through a key of its own
   (`LOOP_CHILD_MAX_SECONDS_WORKER_GATE=7200`). The measurement above `child.sh`'s old max() is real and stays
   honoured — a gate child ended inside its own item's cost is a green change paid for and discarded.
3. **The bound that fired is named.** `child_cap_key <role>` answers the key the cap was read from (the
   role's own when it records one, the floor otherwise), so the transcript and the archive attribute a cut to
   a key rather than to a bare number — the same reasoning issue #1308 gave the clock.

## Alternatives rejected

- **Keep the max() and lower `LOOP_ITEM_GATE_SECONDS` to 2700.** Cheap, but it moves the item gate's meaning
  to make the child bound work, and a gate that genuinely needs longer would then be cut.
- **Floor only, no role key.** Simplest, but it regresses the gate phase: the recorded 2 704 s gate round
  would be ended 4 s before it finished.
- **A per-role table in `run.sh`.** The indirection already exists for turns and context; a second table would
  be a third place to forget when a role is added.

## What the case asserts

`child#…` — with `LOOP_CHILD_MAX_SECONDS=2700` and `LOOP_ITEM_GATE_SECONDS=7200`, `child_cap worker` answers
**2700**; a role recording its own key gets its own value; and `child_cap_key` names the key that fired
(`LOOP_CHILD_MAX_SECONDS_WORKER_GATE` for the gate). The mutation record in `tools/loop/tests/loop-mutations.sh`
puts the max() back and expects the case to fail.

## Evidence

`evidence/red-on-HEAD.log` (the case failing against the max() form), `evidence/green-after-fix.log`,
`evidence/group-child.log`, `evidence/group-driver.log` (89/89), `evidence/group-run.log`
(247 cases, one failure: `run#aContinuationEndedOnTheSameCeilingStopsTooWide`, which is **#1770** — open,
filed the day before this change, and red on the untouched base).
