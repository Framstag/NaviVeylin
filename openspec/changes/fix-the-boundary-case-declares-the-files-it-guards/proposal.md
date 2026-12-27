# Proposal — the boundary case declares the state files it guards

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** The guard case `run#theStartNamesTheBoundaryThatOfferedIt`
(`tools/loop/tests/cases/run-9.sh:580`) declared only `tools/loop/state.sh` (plus the two fixtures), while the change
that added it grew `tools/loop/state-item.sh`, `tools/loop/state-queue.sh` and `tools/loop/state-run.sh`; since the
state entry `tools/loop/state.sh` only sources those family files, a diff to any of them never selected the case in
the suite's `--files`/`--from-git` scope map, so no tier ever ran the case for the files it guards.

**Evidence, verified against the tree (issue #1488, recorded decision 2026-12-20T06:08:03Z).** The item's original
defect is fixed on the base commit (`tools/loop/state-item.sh:31-34` records the boundary on `.current.boundary`
and `.live[]`; `tools/loop/state-run.sh:135-136` prints it), and the recorded decision continues the item to repair
the change's stale declaration rather than retire it. Before the repair, `bash
tools/loop/tests/loop-selftest.sh --files tools/loop/state-item.sh --list` lists no `run#theStartNamesTheBoundaryThatOfferedIt`.
The new red case `driver#theBoundaryCaseDeclaresTheFilesItGuards` fails on base
`ac3e1348bf349bf2f771263468813a4927f022b1` with
`the boundary case must declare tools/loop/state-item.sh, which its change grew: got tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json`
— XML `tests="1" failures="1"` (`2026-12-20T08:20:16Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop's behaviour (requirement
"The start names the pre-screen boundary that offered the item"); `guidelines/Backlog.recipes.md` section 7d
"Refusals, records and the landing" carries the paragraph the original change added.

**Surface counted before the plan.** `tools/look.sh 'theStartNamesTheBoundaryThatOfferedIt'` names the case, its
index row, the archived change and the mutation row. surface: 1 declaration line rewritten
(`tools/loop/tests/cases/run-9.sh:580`), 1 driver case added (`tools/loop/tests/cases/driver.sh:2933`), 1 case-list row
added, 1 dispatch row added (`tools/loop/tests/loop-case-index.sh:659`); no engine file, no layout bound row, no
capability-spec delta.
