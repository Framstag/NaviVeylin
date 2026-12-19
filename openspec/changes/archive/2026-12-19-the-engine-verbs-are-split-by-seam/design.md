# Design

## The seam

The file already answered four questions, and the answers did not call each other except where one family's answer is
another's input:

| file | question it answers |
|---|---|
| `state-common.sh` | where this slot's state is, how it is written, and the two readings an item and a report both need |
| `state-readers.sh` | what one item's event stream spent, and the table a caller reads after a run |
| `state-queue.sh` | which item may start, and what a tick answers |
| `state-run.sh` | what the run itself is: its budget, its base's red, its stop, its wait, its lock, its landings |
| `state-item.sh` | one item's record: start, step, done, and the two refusals recorded beside it |

The entry keeps the docstring (the usage every caller reads), the settings, the `--slot` parse and the verb table. The
split is by line, verified by reassembly: the pieces concatenated in the entry's source order reproduce the original
line for line, which is what the split script asserts before it writes anything.

## Why `state.sh`'s chain and not five free files

A verb file that every caller must source is a file whose order matters: `state-item.sh` reads `child_usage_json` from
`state-readers.sh`, so readers is sourced before item and the entry says so. Declaring that order is what makes the
dependency visible — `driver#aCallToALaterFilesFunctionFails` reads exactly that order and refused the split until
`state-item.sh` sourced `state-readers.sh`.

## The two rules that had to learn about a second entry

Both were written when the engine had one entry, and both encoded that assumption as "the order list" rather than as
"the entry's chain".

1. `layout_order_refusals` compared `run.sh`'s sources with **every** ordered row. Two entries cannot both source the
   whole list, so the rule now reads `run.sh`'s chain as the **head** of the ordered list and requires that no ordered
   row is sourced by nobody. The probe that made it non-vacuous (sources in the wrong order) still holds, and three
   more were added: a second entry sourcing a later block is accepted, an ordered row nobody sources is refused by
   name, and a hole in the head is refused.

2. `print_site_refusals` scanned every row carrying an order, which was the same set as the entry's chain while the
   engine had one entry. Widening it onto the state's five files would have asked the CLI's answers to be declared as
   the run's events — the wrong home for them, and a rule about what the *run* prints extended to what a *command*
   answers. It reads `engine_sources run.sh` now, which is what it always meant.

## What this does not do

- `run.sh` is not split. It holds the entry, the phases and the arms' call sites, and its size is the next item's
  question with a measurement behind it: the report's `volume:` line (#1502) now prints what a child reads, so the
  next split can be argued from a figure.
- No bound is raised. Every new row's bound is the file's size, and `state.sh`'s falls from 1 821 to 177.
