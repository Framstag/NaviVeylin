# Design — one look of the poll names a step that is not running

## Root cause

`wave_wait()` (`tools/loop/gate.sh`) is one poll loop over the wave's slots, and it knows three ways for a slot to be
over: the step wrote its status file, the slot already overran, or the slot's clock reached `step_max`. A step that is
**stopped** — `SIGSTOP`ped from outside, frozen by the host, or a `Z` the gate has not reaped — is alive, so its
status file never appears; it has not overrun; and its clock is short of the bound. The poll therefore has nothing to
say about it for up to `LOOP_GATE_STEP_MAX_SECONDS`, and the only arm that ever touches the step is the bound, which
then reports it as an overrun. Two facts are conflated by that: a step whose clock ran out, and a step that stopped
running. The tally records the first (`rc=124`, a `LOOP-GATE-STEP:` line, an error of that step, and — inside
`--base-red` — a `LOOP-BASERED-STEP:…|1` line), so a base measurement can carry a red no case backs.

## The single fix

One more arm in the same poll, after the bound's arm and before `done_all=0`: the step's **process group** is scanned
for a member in state `T`, and when one is found the step is named once —

```
gate: <command> — the step is stopped, not running (state T); the bound at <n> s is the only thing that will end it
```

— and the bound still ends it. The reader is a function of its own (`proc_group_stopped`), because a command
substitution would fork: the poll's own note (the paragraph above the loop) refuses a `date` per 0.1 s look for the
same reason, and one builtin `read` per `/proc` entry is the cost the poll can afford. `comm` may carry spaces and
parentheses, so the fields are read after the **last** `) ` of the line. `T` is the only state that counts: a `Z`
member is the ordinary churn of a step that is running, and a step that is gone is the bound's business.

The line is remembered per slot (`st_named_stopped`), so a step that stays stopped for its whole clock is named once
rather than 18 000 times, and the scan runs at most once a second per slot (`st_state_at`) rather than once a look: a
state that changes does not need the poll's 0.1 s resolution, and the bound is 1 800 s away.

**Why the group and not the leader — measured, not assumed.** The first form of this arm read the state of
`st_pid[slot]` alone, and `gate#aStoppedStepIsNamedBeforeItsBound` printed nothing for its stopped step until the bound:
a step is a subshell (`set -m`, `( unset …; $cmd; printf … ) &`), so the leader stays in state `S` waiting for the
command that is stopped under it. The base's own note beside `start_step` records the same shape from the other end —
a step found in state `T` "with its whole subtree" — so a leader-only look could not have named the 2026-11-16
incident either.

## Blast radius

- `tools/loop/gate.sh`: one function, one line in `wave_wait`'s `local` list, two arrays beside the other slot
  arrays, one arm — and one case more in the gate's own case file.
- `tools/loop/tests/cases/gate.sh`: one declared case and its body; `tools/loop/tests/loop-case-index.sh`: one arm;
  `tools/loop/tests/loop-mutations.sh`: one record.
- `tools/loop/layout.tsv`: three bounds and one `owns` cell, each with its reason beside it.
- `guidelines/Backlog.recipes.md` (section 7b): one paragraph.
- No state file, tally format, exit code or profile key changes: a step that runs is untouched, and a stopped one
  behaves as before with one line more.

## Alternatives the evidence eliminated

- **End a stopped step early.** The bound is the engine's one authority over a step's clock; a second authority that
  ends a step because it is not making progress would need a threshold of its own, which is a second bound by another
  name, and it would break the property `gate#aStepIsBoundedAndTheOverrunNamesIt` asserts — the bound ends a step, not
  a guess about it. The item says so itself, and the delta keeps it.
- **Watch the step's output file's mtime and declare a step wedged after N idle seconds.** That is the same second
  clock, and it is wrong for a legitimate step: a `./gradlew` that compiles for 400 s with no output is silent and
  healthy (the profile's own gate spends 345 s in one step, `guidelines/Build.md` §2c).
- **Read the leader's state alone.** Measured in this change's own first attempt: the leader is a subshell waiting for
  its command, so it reads `S` while the stopped process is its child, and the case printed nothing until the bound —
  the arm would have been dead code for the incident it was written for.
- **`kill -0` as the test.** It returns success for a stopped process — a stopped process exists — so it cannot tell
  "alive and running" from "alive and not running"; it is what `loop_end_group` and the case's own wait loop use to
  ask a different question.
- **`ps -o stat= -p <pid>` per look.** One fork per look per slot, at 0.1 s, which is the cost the poll's own note
  refuses for `date`.
- **Print the line from the bound's arm instead** (i.e. say "stopped" in the overrun line). The operator then learns
  the fact 1 800 s after it happened, which is exactly the incident this item is about; and the overrun line must keep
  meaning "this step's clock ran out".

## Rollback

`git revert` of the landing commit: the arm, the reader, the case, the arm's dispatch, the mutation record, the three
bounds, the paragraph and the delta all go back together, and nothing outside `tools/loop/` and two documents was
touched.

## Open decisions

none

The item's fix is one mechanism, the bound stays the engine's only authority over a step's clock (the item's own
"deliberately not part of this"), and no option this tree leaves open was recorded for the item.
