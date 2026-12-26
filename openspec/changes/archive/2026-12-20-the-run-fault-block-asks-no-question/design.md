# Design — the run-fault arm asks no question

## Root cause

`tools/loop/evidence.sh`'s `block()` writes `outcome="blocked"` for every class, and the blocked arm of
`tools/loop/run.sh` escalates every block. The fallback it uses when neither the reviewer nor the worker wrote a
decision invents the only two-way choice a block leaves — "retry the item, or abandon it" — even when the class is
`child-failed`, `uncommitted` or `unverified`, which say nothing about the item.

## The classification is already there

`evidence.sh`'s `class_core` already answers a class for every block, and the classes are not alike:

| class | what it says | whose |
|---|---|---|
| `child-failed` | the child exited short of its bound, or answered nothing | the run's own |
| `uncommitted` | the report claims work the tree does not carry | the run's own |
| `unverified` | the gate result is not the tally it names | the run's own |
| `outside-write` | a child changed the project's own tree | a finding about the child's reach |
| `refused` | the reviewer refused the change | a finding about the item |
| `unmergeable` | the landing the item names cannot be taken | a finding about the item |
| `child-blocked` | the child blocked on something it named | a finding about the item |

The arm reads the class before it decides, which is the change: a class in the first three ends the attempt as a
`cut`.

## What a cut carries

`state.sh done --result cut --stop-reason <class>` records the run-fault class beside the cut in the field the record
already carries, `stopReason`, so the report prints it as the cut's reason with no second vocabulary beside it. A `cut`
that claimed a class naming a finding about the item would say two contradictory things in two fields, so
`state-item.sh`'s `cmd_done` refuses `outside-write`, `refused`, `unmergeable` and `child-blocked` beside a `cut` —
the refusal is the guard that keeps the arms from drifting into one another, and it is asserted, not trusted.

## What the next run does

Nothing new: the item has no decision label, no queue entry and no comment, so the next pre-screen reads it as an
eligible item with an unlanded attempt and starts it again. That is the treatment an item a bound keeps ending already
gets.

## Blast radius and rollback

The production edits are eight lines in `tools/loop/run.sh` and eight in `tools/loop/state-item.sh`, plus their
bounds in `tools/loop/layout.tsv`, two mutation records in `tools/loop/tests/loop-mutations.sh`, four cases and the
paragraph in `guidelines/Backlog.recipes.md`. A rollback is the reverse of those same edits; no state file format,
branch or tracker rule changes.

## Alternatives eliminated

- **Suppress the sentence only** (leave the block and its label): the decision label, the comment and the queue entry
  remain, so the queue still holds entries nobody can answer and the cap still counts them. The evidence of #894 and
  the census of 2026-11-05 (8 of 18) name the cost of the whole escalation, not of the sentence alone.
- **A second outcome word beside `cut` and `blocked`**: `cut` already means the attempt ended without a finding about
  the item, and `stopReason` already carries why; a third result would split the readers and the streak rule for no
  fact that is not already recorded.
- **Leave the refusal to the run arm alone**: then a hand-written or future arm could record a cut carrying a
  finding-about-the-item class, and the record would say two contradictory things in two fields; the writer is the only
  place that can refuse that pair before it is written.
