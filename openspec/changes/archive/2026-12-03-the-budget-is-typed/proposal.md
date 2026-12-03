## Why

The rule that decides whether a run may start another item has two homes. Four of its five conditions live in one
`jq` filter in `cmd_next`, the fifth in a second filter plus shell arithmetic over its tab-separated output, and the
sentences a run prints are assembled by hand from both. A reader asking "why did the run stop" therefore has to read
a filter, a `read -r`, two `printf`s and a comparison to answer one question, and the protocol the Java core exists to
hold (design D2, `loop-protocol-core-in-java`) is held in only half of it.

Measured on 2026-11-28: the container #908 was refused `too-wide` twice in one evening (21:30 and 21:57) because one
diff carried three verbs' worth of change. This is one of them, on its own.

## What changes

`tools/loop/core/Budget.java` answers the decision: `budget --state <file> [--streak N] [--floor-minutes N] [--now
<epoch>] [--reason|--item]` printing `{decision, reason, item, resumeAt}`. `cmd_next` calls it once and prints the
object's own `reason` or `item`; the quota probe after it is unchanged, because that command is the project's and the
run owns only when it is asked.

## What it does not change

The five sentences, their order, the exit codes `0`/`3`/`6` and every figure they name — the shipped stop cases assert
them and they pass unchanged. `--now` exists so a case can fix the clock; a run passes nothing and the verb reads the
host's clock, as the filter's `now` did.

## Supersedes

`openspec/changes/the-bounds-spend-and-budget-are-typed/` carried this as one of three requirements in one delta, with
its tasks marked done and none of the code present (`tools/loop/core/Budget.java` did not exist, and
`core#theBudgetDecisionIsOneObject` was in no case list). #908 splits that plan three ways; this change is its budget
third, and the plan itself is retired with the split.
