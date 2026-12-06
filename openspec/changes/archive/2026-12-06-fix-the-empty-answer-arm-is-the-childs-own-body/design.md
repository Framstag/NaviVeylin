# Design — the empty answer's arm is `child.sh`'s two bodies

LOOP-ROUTE: guidelines/Backlog.md §7

## Root cause

`tools/loop/phases.tsv:31` is the row the table gives the `item` phase at order 6, and it names `child.sh` as the file
that performs it — the owner `driver#anOwnedFunctionIsInItsOwnersFile` reads. The body the row describes stood in the
entry: `tools/loop/run.sh:1054-1125` of the run's base `1a2ad0dd9f95955f3beb78a01ddf7d36c48271c2` held the arm in one
`if`, from the comment that argues it to the step record the retry's own exit is written on. The row's column was
right and the tree disagreed with it in the way the four arms lifted before this one disagreed (#1183, #1185, #1226,
#1227): nothing in the tree states that a phase body belongs to its owner, so the gate could see neither half, and a
reader of the arm read it at the entry's depth with the loop's `break`/`continue` edges three screens below.

## The single fix

Move the arm into `child.sh`, in the same shape its neighbour `continuation_phase` already has: a preparation that
composes and decides, and a phase that starts the child and records what it ended on.

- **`empty_answer_prep`** — everything the base arm did before it started a child: the tree reading (the worktree's
  HEAD against `base`, then `git status --porcelain`, both halves because a child's work is uncommitted until the run
  commits it), the three guards, the `LOOP_RETRY_MAX` entry, the `worker-continuation.md` render into
  `worker-prompt-retry.md` with `PATCH=none` (there is no patch — the work is the tree as it stands), and the
  `change-not-answer-retry` emit. Its output is `empty_answer_ask`, `1` or `0`.
- **`empty_answer_phase`** — `run_child`, the three names the outcome arms below read, the reading of the project
  tree the child left, and the `step A --name worker-answer-retry` record. It is guarded by the same
  `empty_answer_ask`, so a caller that skips the `if` asks nothing.

The one edge between them is a value and not control flow, which is what makes the bodies callable: the base arm
needed no edge at all because it was inline, and a `break` or a `continue` inside a function would be the caller's
loop's, not the arm's (the reason #1185's worktree arm had to become values).

## The entry keeps its site

`run.sh:1060`'s `progress item` line stays in the entry, because the phase's report is the entry's, and
`driver#theSourceOrderIsDeclared` reads the phase's site there. The entry keeps the `if` on `empty_answer_ask` around
it so the line is printed only when the child it describes is about to be started; the two calls sit beside it at
`run.sh:1058` and `:1061`.

## Behaviour is unchanged, and that is checkable

`evidence/arm-vs-region.log` compares the deleted region with the two bodies under one normalisation — whole-line
comments, blanks, indentation and a line's trailing backslash dropped, order kept. The diff is the two bodies'
headers, the two braces that close them, `empty_answer_ask=0` / `=1`, the early return that reads it, and the
`progress item` line that stayed in the entry. Nothing else differs, so the arm asks once more under exactly the
conditions it did before, spends one entry of the same budget, and writes the same event and step.

## The declarations

The rule is `guidelines/Backlog.md:437`'s, in its "two files describe the engine" paragraph: the behaviour a report
line or a refusal comes from lives in the file whose `owns` cell names its function, and a function defined in a file
that does not own it reddens the suite. So `child.sh`'s `owns` cell in `layout.tsv:21` gains the two names and its bound stays at `1293` (the file reads 1114
lines, inside the number #1227 argued for); `shared.tsv` declares the two new names `child.sh` → `run.sh`,
`retry_max` and `retry_spent_child_start` `run.sh` → `child.sh`, and adds `child.sh` to the readers of
`change_answered` and `outside_write_decides`. Mutation `970.1` in `tools/loop/tests/loop-mutations.sh:1316` is
retargeted from `run.sh` to `child.sh`: its expression quotes the guard line, and that line is in the new file now.
No record is written under `1232.1`.

## Open decisions

none

(The work package names the unit's five files, what it must not touch, and the one mutation it retargets, so the
unit leaves the worker no choice to make.)

## Blast radius

Five files. `run.sh` loses 70 lines and gains 7 (four of comment, the call to `empty_answer_prep`, the `if` that
keeps the site, and the call after it); `child.sh` gains 81; `layout.tsv`, `shared.tsv` and `loop-mutations.sh` gain
a cell each, four rows and one word. No case, no fixture, no harness row, no bound raised, and nothing the gate's plan reads moves.

## Rollback

Revert the commit: the arm returns to `run.sh:1054-1125` as the base carries it, the two names leave `child.sh`'s
`owns` cell and `shared.tsv`'s rows, and `970.1` names `run.sh` again — the state the base is in, with the driver and
the three run cases that read the arm green again. Nothing outside these five files refers to the two names.
