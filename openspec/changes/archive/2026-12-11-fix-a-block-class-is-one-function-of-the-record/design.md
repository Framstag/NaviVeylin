# Design — a block class is one function of the step's record

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Root cause

`block` (`tools/loop/evidence.sh:21`) is the whole of a block's record: the arm that blocks calls it with a class and a
reason, and those three globals are the only place the verdict exists. So the class is a string written at the site, the
reason is a string built at the site, and nothing but starting the site can read either. The four `outside-write` sites
(`tools/loop/review-arm.sh:107`, `tools/loop/run.sh:1636`, `tools/loop/run.sh:1915`, `tools/loop/run.sh:1921`) each
rebuild the same sentence around the same three facts — who wrote outside the worktree, the difference the run recorded,
and the process the run could tie to it.

## The single fix

`class_outside_write` (`tools/loop/evidence.sh:974`) is the class, and it is a pure function of the record:

- **Input**: `<site>`, one of `review-round`, `child`, `round-2-worker`, `round-2-tail`. Everything else it reads through
  `step_input_field` — `child`, `outside_write_note`, `outside_write_attributed` — the three sources the record gains here
  (`tools/loop/evidence.sh:937`).
- **Output**: two lines, the class (`outside-write`) and the reason, printed for the caller. Nothing is set: not
  `outcome`, `stop_reason`, `blocked_reason`, and not the sites' `review_verdict`.
- **A site it does not know** exits 2, so a typo is a refusal and never a guessed verdict.

The three sources are the entry's own locals, read once by `step_input_read` exactly as its four existing ones are
(`child.sh:671` fills the note and the attribution; `run.sh:1636` names the child), and `null` when a source carries
nothing — the record's own rule, unchanged.

The record's requirement ("The step's input is one named record") is **not** modified: it states what the record holds and
not that it holds nothing else, and the three sources are the class's, named by the requirement this change adds. Its case
`step#theInputRecordCarriesWhatTheArmsRead` still passes, because a field it does not fill is `null`.

`block()` stays as it is. The nineteen arms keep writing the globals until `#1169-c` re-homes them, which is what lets this
class land and be proved on its own.

## Blast radius

- The engine: one function and three optional arguments on `step_input_read`; no existing caller changes, since the three
  new arguments are trailing and every call site passes five.
- The suite: one cases file, one dispatch arm, one mutation record, one bound row and two raised bounds
  (`tools/loop/layout.tsv:23`, `:38`, `:69`), and the `events.tsv` composers row for a print-only function.
- The guideline: one paragraph in that section of `guidelines/Backlog.recipes.md`.
- Nothing the app builds is touched: the gate's whole selection is the loop's own suite, and the change touches no
  compiled path.

## Rollback

Delete `class_outside_write` and the three record sources; the arms never call the class, so no behaviour moves either
way. The case goes with them.

## Alternatives the evidence eliminated

- **Re-homing the four sites now.** Eliminated: the sites also set `review_verdict` beside their `block` call and two of
  them sit inside a loop that reads the result on the next line — that is `#1169-c`'s surface, and doing it here would
  make one change answer for nineteen sites.
- **Passing the three facts as arguments instead of record fields.** Eliminated: the item's unit is "one function that
  takes the input record", and arguments would leave the record the place a caller reads only by convention — the state
  `#1315` was written to end.
- **A class table (one associative array) instead of one function per class.** Eliminated: the item's unit is one
  function per class with its own case, and a table cannot be proved one class at a time.

## Open decisions

none
