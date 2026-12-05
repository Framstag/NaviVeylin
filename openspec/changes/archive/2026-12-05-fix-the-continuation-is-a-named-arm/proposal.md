# The item's continuation is `child.sh`'s own body, and the entry keeps its sites

- LOOP-ROUTE: guidelines/Backlog.md §7a

## Why

`phases.tsv:30` has named `child.sh` as the owner of the `item` row at order 5 since #1183, and
`driver#anOwnedFunctionIsInItsOwnersFile` reads that column against the file's own functions. The row named the file
that performs a child's supervision, while the phase's body — the run's own deadline, the kept patch the ended worker
left, the applier's step, the continuation prompt and the child it starts, and the `step A` record that names the
reading the child ended on — stood in the entry, `run.sh:1005-1080` of the base `9cf616e9a3c496f4f5090623ee6792535810f2e4`,
inside the entry's item loop. The gate could see neither half: the row was green because `child.sh` does hold functions,
and the entry carried that body with no row naming it.

This is the same defect the chain already lifted three times — the pre-screen's arm (#1183), the worktree's (#1185) and
the worker's (#1226, the unit this one was blocked by) — and it is the arm the worker child's own bound hands the item
to. The row's owner was already right; what was wrong was that the body stood somewhere else.

- **root cause** — the file the `item` row at order 5 names holds the supervision of a child but not the bodies that
  decide a continuation, render its prompt and start it, so the row's claim is unread against the tree and the entry
  carries a phase body beside the arms it enters.
- **red case** — `run#theContinuationArmIsTheChildsOwnBody`, red on the base: `the attempt's patch, reason and prompt
  are a function of the file its row names: expected '1', got '0'` (`evidence/red-on-head.log`, 2026-12-05).
- **requirement** — `agent-issue-loop`, "The engine's phases are declared in a table": a phase's body lives in the file
  its row names, and the entry keeps only the sites that report it; a body that leaves the entry's loop hands back a
  value instead of taking the edge.
- **route** — `guidelines/Backlog.md` section 7a, "Running one item: the script, the child and the package".

## What changes

- `tools/loop/child.sh` — two bodies beside `worker_phase`:

  - `continuation_prep` — the deadline `run.sh` read (`.run.deadlineEpoch`, refused when it has passed), the patch the
    ended child left (`leftover_patch`), which reading ended it decides the step (`worker-continuation` for the stop,
    `worker-checkpoint` for the checkpoint, issue #856), the applier (`worktree.sh continue-item`) with its
    `continuation-resume.log`, the patch's own file/hunk/path counts, and the `worker-continuation.md` render with the
    same placeholder pairs the entry filled. It sets `continuation_continue` for the second body and prints the three
    `progress note` verdicts a chain that does not continue leaves.
  - `continuation_phase` — the `progress item` site, `run_child` into `worker-continuation-report.md`, the two names
    the outcome arms below read (`worker_report`, `worker_exit`), the ceiling reading of issue #956
    (`continuation_too_wide`, `continuation_phases`), and the `step A --name "$continuation_step"` record. It returns
    `1` where the arm broke the chain and `0` where the loop went on.

- `tools/loop/run.sh` — the body becomes two calls inside the loop the entry keeps
  (`run.sh:1006-1020`): `continuation_prep` at `run.sh:1011` and `continuation_phase || break` at `run.sh:1018`, with
  `continuations_done`/`continuations_max` still the entry's, because the cap is the chain's and not the arm's. The
  `progress item` site stays where it was, in the entry (`run.sh:1016`), reading the two names the preparation handed
  back. The names the outcome arms read are left set by the bodies, because bash assigns in the caller's shell.
- `tools/loop/layout.tsv` — `child.sh`'s row owns `continuation_prep` and `continuation_phase`, names both in its
  note, owns the `note` kind its bodies print, and states the file's own length as its bound (984 → 1293, the 1033
  lines plus the quarter); `tests/cases/run-8.sh`'s bound follows the case it gained (1068 → 1393).
- `tools/loop/phases.tsv` — the `item` row at order 5 keeps `child.sh`: it already declares exactly what the bodies
  read (`continuation-patch item_dir`) and write (`worker-prompt-continuation.md worker-continuation-report.md`), so
  the row moves no line here.
- `tools/loop/shared.tsv` — `continuation_prep` and `continuation_phase` declared as `child.sh`'s and called by
  `run.sh`; `continuation_listing` declared as `run.sh`'s and read by `child.sh`; `progress` gains `child.sh` and
  `deadline_epoch` loses `run.sh` and gains `child.sh`, because the bodies that read them moved.
- `tools/loop/tests/cases/run-8.sh` — `run#theContinuationArmIsTheChildsOwnBody`, entering the run at the arm with the
  suite's own stub child held past the checkpoint, and reading the declarations that keep the bodies where the row
  says they are.
- `tools/loop/tests/loop-case-index.sh` — the case dispatched.
- `tools/loop/tests/loop-mutations.sh` — new record `1227.1` renames `continuation_prep`, so the row names a body the
  file no longer defines; record `278.2`'s file and pattern follow the checkpoint step's line into `child.sh`.
- `openspec/changes/fix-the-continuation-is-a-named-arm/specs/agent-issue-loop/spec.md` — the `phases.tsv` requirement
  MODIFIED: a fifth scenario, the run entering at the continuation arm.

surface: 1 case added, 0 rewritten, 0 fixtures realigned — `tools/look.sh 'phases.tsv' --path tools/loop`.

## Scope: what this unit does not lift

The item's stated range ends at the arm's `done` (`run.sh:1080` of the base). The gate section that follows it
(`run.sh:1082` onward, `tail_after_gate` and the outside-write reading) is a different unit of the chain the owner's
2026-12-05 split created: it stands where it was, unchanged, and this change touches no line of it.

## Blast radius and rollback

The entry loses 71 lines and gains 11 (six of comment, two of call, three of the site's own `if`); `child.sh` gains
88. Nothing else in the entry moves: the loop's own cap, the arms below it and the `progress item` site it prints
before the worker arm are untouched. Behaviour is unchanged by construction — the two bodies are the deleted region's own text, comments and
indentation aside, which `evidence/arm-vs-region.log` records — and the only semantic difference is that the region's
statements stand shallower, inside functions, and that its `break`s are returned as `1`. Rollback is the revert of the
eight files.
