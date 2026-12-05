# Design — the pre-screen arm is a named arm, with its body in the file its row names

- LOOP-ROUTE: guidelines/Backlog.md §7

## The root cause

`phases.tsv` reads `owner` as "an engine script the layout table carries, that is not the entry, and whose `owns` cell
holds at least one function" (`tools/loop/tests/loop-cases.sh`, `phases_owner_refusals`), and nothing more: the check
cannot tell "the file whose body performs this phase" from "a file that holds a function". The two `pre-screen` rows
named `tools/loop/prescreen.sh`, which performs none of the phase — the entry `bash`-es it as a program — while the
phase's body stood as fourteen lines of the entry at `run.sh:744-794`. So the row was green and false at once, and the
one thing the table exists for, a phase whose body can be found from its row, was the one thing nothing read.

## The single fix

The body moves into a functions-only engine file, `tools/loop/prescreen-arm.sh`, and the two rows name that file.

- `pre_screen <log>` — the dry-run switch (`--dry-run` when `dry_run` is 0), and the call itself, streamed through
  `tee` into the log the entry hands it, under `set -o pipefail` in a subshell so the pipeline's status is the
  pre-screen's own. It returns that status rather than acting on it (issue #191's streamed call, unchanged).
- `pre_screen_verdict <status>` — the adoption a previous attempt's branch owes (`adopt_finished_exclusions`), the base
  that adoption moved (`base=$(loop_state get run.base)`), the pre-screen's own decision verdicts
  (`escalate_prescreen_decisions`), the three verdict arms (`0` on, `3` nothing eligible, anything else the refusal that
  records its reason through `stop_run`), and the dry-run report.

The entry keeps what is the entry's: the log path (`stage_dir` is the entry's own state, read again at `run.sh:1160`),
both `progress pre-screen` sites, and the status pair the second site prints. That is the shape the phase table is read
for — `phases_sites` scans the entry's `progress` lines, so a body that reported itself would leave the two rows with no
site and redden all three structural cases. The split's only observable difference on the refusal path is which process
prints the second site, and it is the same process as before: the entry, before the verdict runs.

## Blast radius

- `tools/loop/prescreen-arm.sh` — new, 79 lines; `pre_screen` and `pre_screen_verdict`; sources `lib.sh` and
  `leftovers.sh`; a source guard, as the engine's other sourced files carry.
- `tools/loop/run.sh` — the body leaves (46 lines deleted), the source line and the site block arrive (9 inserted); the
  region is `run.sh:746-757` in the landed tree.
- `tools/loop/layout.tsv` — one row: bound 99, order 5, `owns` = the two functions, `kinds` = `-` (the file reports
  nothing; the entry does).
- `tools/loop/phases.tsv` — the two `pre-screen` rows' `owner` becomes `prescreen-arm.sh`; `reads`, `writes`, `statuses`
  and `order` are unchanged, because the phase reads, writes and reports what it did.
- `tools/loop/shared.tsv` — 11 rows added or extended, read both ways by `driver#theSharedNamesAreDeclared`.
- `tools/loop/tests/cases/prescreen.sh` — one case, 28 lines; `tools/loop/tests/loop-case-index.sh` — its dispatch arm;
  `tools/loop/tests/loop-mutations.sh` — record `1184.1`.
- No bound rises: 1206 of 1337 lines in the cases file, 79 of 99 in the new file, 3109 of 3497 in the entry.

## Rollback

Delete `prescreen-arm.sh`, restore `run.sh:744-794` from the base, drop the layout row, put `prescreen.sh` back in the
two phase rows, revert the eleven `shared.tsv` rows, and remove the case, its arm and the record. Nothing else reads
the new file, so a rollback cannot change what a run does.

## Alternatives the evidence eliminated

1. **Owner as `prescreen.sh` with a source guard** (the item's Option 1) — moving the two functions into the program
   file would give one file both roles (sourced library and started program) and make the row name the file the phase
   *starts* and the file that *performs* it at once. Eliminated by the recorded decision `D`: a functions-only file, and
   the row names it.
2. **A named subcommand of the program** (Option 2) — `bash prescreen.sh pre-screen` keeps the entry's body in the entry,
   which is the fact this unit moves. Eliminated by the decision.
3. **The arm reporting itself** — the two `progress pre-screen` lines inside `pre_screen`/`pre_screen_verdict`. It reads
   naturally, and it empties `phases_sites` (which scans the entry) of both sites: the row count check would refuse the
   table and `#1183`'s three structural cases would have to be rewritten for one unit of its own chain. Eliminated by
   measurement, not taste.
4. **`pre_screen` setting a file-level `prescreen_status` the entry then prints** — one more shared name across the two
   files for a value the `prescreen_status=0 … || prescreen_status=$?` pair already carries in the entry. Eliminated by
   the declaration the table would have had to grow.
