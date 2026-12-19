# Proposal — the start names the pre-screen boundary that offered its item

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `tools/loop/state-queue.sh:165-214` (`cmd_queue`) writes `.queue` and `.excluded` from the
pre-screen's records but records no identifier for that reading or the moment it read;
`tools/loop/state-item.sh:14-38` (`cmd_start`) writes `.current = {issue, change, phase}` and a `.live[]` row of
`{issue, change, step, since, lock}` with no boundary; and `tools/loop/state-run.sh:120-162` (`cmd_show`) prints
the current item without one. Once a later pre-screen replaces `.queue`, nothing in the state says which reading
offered the item in flight. The issue's old `state.sh` line 597 and lines 393-433 are now `state-item.sh` and
`state-run.sh` after the #1503 split, and the defect is unchanged there.

**Evidence, verified against the tree (issue #1488).** The red case
`run#theStartNamesTheBoundaryThatOfferedIt` fails on base `0e50bfa9a56e73264426e65375be601815309571` with the guard
absent: `the queue write records the pre-screen pass's own identifier: got empty` — XML `tests="1" failures="1"`
(`2026-12-19T15:06:00Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. On the base,
`state.sh queue` leaves `.run.prescreen` unset on a successful reading (`tools/loop/state-run.sh:336-345` writes it
only when the boundary pre-screen fails), `state.sh start` copies nothing from it, and `state.sh show` cannot print
what was never recorded.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop state's record;
`guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph this change
adds, beside the #1472 paragraph on the boundary pre-screen.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 4 engine files edited (`state-queue.sh`, `state-item.sh`,
`state-run.sh`, `prescreen.sh`), 4 layout rows realigned, 1 mutation row added, 1 guideline paragraph added —
`tools/look.sh 'cmd_start|cmd_show|cmd_queue' --path tools/loop --files` (12 matches in 6 files before the fix;
the added case names are 3 matches in 2 files).

**The single fix.** A successful `state.sh queue` write records the reading boundary on `.run.prescreen` as
`{id, at}` — the pass identifier and the moment the pre-screen read, supplied by `prescreen.sh` and generated as a
fallback when `queue` is called directly. `state.sh start` copies that boundary into `.current.boundary` and the
new `.live[]` row's `boundary`, and `state.sh show` prints it beside the current item, so a later queue replacement
does not erase which reading offered the item in flight. Additive; rollback is deleting the new fields from
`.run.prescreen`/`.current`/`.live[]` and the show suffix.
