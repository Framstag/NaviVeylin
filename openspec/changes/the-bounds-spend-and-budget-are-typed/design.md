# Design — three verbs, one boundary, and nothing a caller can tell

## Context

See `proposal.md` — Why. The constraints are the predecessor's, unchanged: 436 shell cases drive the engine by CLI, so
the boundary stays; the compile path, the digest cache and the second case source already exist
(`loop-protocol-core-in-java`); `tools/loop/**` may name no project value.

Two of these three verbs are *replacements of working arithmetic*, which is a different risk from the state and the
verdict: the budget's decision decides whether a run spends its last minutes, and the spend's figures are what the
report claims a run cost.

## Goals / Non-Goals

Goals: one home for the bounds, the spend and the budget; identical output; the protocol's words spelled once.

Non-goals: changing who decides a stop (the run's `state.sh next` still decides, the core only computes), changing any
figure the report prints, and the two protocol values the predecessor already moved.

## Decisions

### D1 — `budget` computes, `state.sh next` decides

Alternatives:

- **`next` becomes a thin wrapper whose exit code the core picks** (rejected): `next` exits 0, 3 and 6, and the run's
  pause path reads its text (`resume-at <epoch>`). Moving the exit codes is a behaviour change with its own red case,
  and it would put a tracker-shaped wait into a typed verb.
- **Leave the budget in shell** (rejected): it has the most conditional paths of any verb (the item cap, the deadline,
  the refusal streak, the remaining-time floor, the quota hold) and is therefore the place where a stringly comparison
  costs most when it is wrong.

Chosen: `budget` answers one object (decision, reason, item it may work, resume instant when the reason is a wait);
`state.sh next` prints its text and returns its codes from that object.

### D2 — `spend` folds the stream once, and the report prints its answer

Alternatives:

- **`spend` answering per question** (turns, then tokens, then context) (rejected): four calls per item where one
  fold answers all four, and the report would then order its own arithmetic again.
- **Leave the folds in `jq`** (rejected): 47 call sites are the largest single block of the stringly protocol, and the
  context worst case is a `max` over a stream — the kind of expression that is right until a rotation changes the
  stream's shape.

Chosen: one verb, one object, one line per figure unchanged in `report.sh`. A rotated record is read as the lower
bound it is, and the object says so rather than silently reporting a smaller maximum.

### D3 — `bounds` answers the resolution, not the enforcement

Alternatives:

- **`bounds` also decides whether the child is ended** (rejected): ending a child means killing a process group,
  which is the supervision's business and stays shell (`run_child`).
- **Leave the five readers in shell** (rejected): the resolution has three key shapes (role, role-and-class, the plain
  default) and nothing proves the matrix — a test of it as shell cases would cost a JVM-less process per row and
  would still not show the fallback chain.

Chosen: the verb answers (key, value, fired) and the shell still forks and kills; a Java case walks the matrix, and a
shell case proves the one end-to-end effect (a bound that fires ends the child with the reason the vocabulary names).

## Risks / Trade-offs

- **A figure changes by rounding** → the report's lines are compared byte-for-byte on a fixture stream, so a change is
  red, not discovered in a report a person reads.
- **`next` returns a different code on one path** → the shipped stop-condition cases are the net and the task forbids
  changing a case body; a case that has to change is a finding, not a task.
- **A rotated stream reports a smaller maximum** → `spend` names the rotation in its object and the report's line
  gains the same note it already has for a rotated child stream.
- **The vocabulary check fires on an unchanged spelling** (`resume-at` is printed by `next`, not by the core) → the
  check's rule is "spelled in the core and in nothing else", and the printed form is a rendering of the core's answer;
  the case names the two strings it allows and why.

## Migration Plan

1. `bounds` first (the smallest matrix, and the shell side is five call sites).
2. `spend` second, with the report's spend lines compared byte-for-byte.
3. `budget` last — the arithmetic with the most paths, after the pattern and the report are proven.
4. Retire the `jq` expressions each verb replaces and record the count.

Rollback: revert the commit; every task leaves the CLIs and exit codes as they were.

## Open decisions

none
