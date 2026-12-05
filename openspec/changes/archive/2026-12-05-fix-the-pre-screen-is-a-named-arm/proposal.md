# Fix: the pre-screen arm is a named arm, with its body in the file its row names

- LOOP-ROUTE: guidelines/Backlog.md §7

## Why

**Observed.** The entry's pre-screen is the first phase a run pays: `tools/loop/run.sh:744-794` (measured on the base
`17bd00be`) held the whole of it — the dry-run switch the call is started with, the log its output is kept in, the
streamed call itself, the adoption a previous attempt's branch owes, the base that adoption moves, the escalation of
the pre-screen's own decisions, the refusal arms that end a run whose pre-screen reached no verdict, and the dry-run
report — as fourteen bare lines of the entry. `tools/loop/phases.tsv:26-27` named `prescreen.sh` as the owner of both
`pre-screen` rows, and `prescreen.sh` is not the file that performed any of it: it is the program the entry *starts*.

**The mechanism, in one sentence.** An owner is read as "the file whose `layout.tsv` row owns some function"
(`phases_owner_refusals`), so a row naming a program that holds unrelated functions passed while the phase's body stood
in the entry — the table could not go red for the one fact it exists for, and no case could enter a run at that phase
without the entry paying every phase before it.

**The red case.** A moved body is not a defect on the base, so the unit's red is its mutation record: renaming the `3`
arm of `pre_screen_verdict`'s case (`tools/loop/tests/loop-mutations.sh`, record `1184.1`) turns
`prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible` red, and restoring the file turns it green again
(`evidence/mutations.log`). The new case reads the arm's own end, which is the shape the record guards.

**The owning requirement.** `openspec/specs/agent-issue-loop/spec.md:7693`, "The engine's phases are declared in a
table" — the phase's owner is the engine script whose body performs the phase. **The owning guideline section.**
`guidelines/Backlog.md` (the section the route above names, "The loop") states the rule this change obeys: the
behaviour a report line or a refusal
comes from lives in the file whose `owns` cell names its function, and a change that defines a function elsewhere or
alters the source order must correct the row in the same change. The section owes no edit: this diff changes no rule,
it makes an existing row true.

## What Changes

**What the item delivers.** A functions-only engine file, `tools/loop/prescreen-arm.sh`, holding two functions:
`pre_screen` (the dry-run switch, the streamed call and its log path, its exit status handed back) and
`pre_screen_verdict` (the adoption, the base it re-reads, the escalation, the three verdict arms, the dry-run report).
The entry keeps both `progress pre-screen` sites and the log path they name — the entry reports a phase and its owner
performs it, which is the shape `phases_sites` reads — and the second site prints the status the arm handed back
against the same `prescreen_status=0 … || prescreen_status=$?` pair the lines carried before, so the run's output,
its exits and its state are what they were.

**The declarations.** A `layout.tsv` row for the new file (bound 99 = its 79 lines plus the quarter, order 5 — after
`child.sh` at 4, which is where `run.sh` sources it), the two `phases.tsv` rows' owner moved from `prescreen.sh` to
`prescreen-arm.sh`, and `shared.tsv` read both ways: `pre_screen` and `pre_screen_verdict` (`prescreen-arm.sh` →
`run.sh`), `end_run` and `escalate_prescreen_decisions` (new rows, `run.sh` → `prescreen-arm.sh`), and
`adopt_finished_exclusions`, `dry_run`, `LOOP_DIR`, `loop_emit`, `LOOP_OK`, `loop_state`, `stop_run` extended with the
arm as a reader.

**The case.** `prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible`, in `tools/loop/tests/cases/prescreen.sh` with
its arm in `tools/loop/tests/loop-case-index.sh`: it enters the run at the arm, where nothing before it exists, and
reads the `3` arm's own end.

**Surface.** `surface: 1 case added, 0 rewritten, 0 fixtures realigned, 3 tables edited, 1 mutation record —
tools/look.sh 'run\.sh:7[0-9][0-9]'` → 29 matches in 18 files, of which the 28 under `openspec/changes/archive/` are
frozen records of changes that already landed, and the one live citation is the `layout.tsv` row this change adds.

## Impact

- `tools/loop/run.sh` — 9 insertions, 46 deletions (the body leaves, the two sites and the log path stay).
- `tools/loop/prescreen-arm.sh` — new, 79 lines, sourced by the entry at order 5.
- `tools/loop/layout.tsv`, `tools/loop/phases.tsv`, `tools/loop/shared.tsv` — one row added, one owner moved on two
  rows, eleven rows added or extended.
- `tools/loop/tests/cases/prescreen.sh` — 28 lines (one case), `tools/loop/tests/loop-case-index.sh` — one arm,
  `tools/loop/tests/loop-mutations.sh` — one record.
- No compiled file, no device and no fixture: the gate is the loop's own suite, `tools/loop/tests/loop-selftest.sh`.
