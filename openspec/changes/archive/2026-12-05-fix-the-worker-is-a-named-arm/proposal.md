# The item's worker is `child.sh`'s own body, and the entry keeps its site

- LOOP-ROUTE: guidelines/Backlog.md §7a

## Why

`phases.tsv:29` has named `child.sh` as the owner of the `item` row at order 4 since #1183, and
`driver#anOwnedFunctionIsInItsOwnersFile` reads that column against the file's own functions. The row named the file
that performs the child's supervision, while the phase's body — the work package, the reference and the prompt
rendered beside it, the bound check on that prompt, the child itself and the step that records its exit — stood in
the entry at `run.sh:980-1044`, in the base commit `171952ea0211142a8f8143a955a7a06c68f03400` — forty statements,
comments and blank lines aside, in the middle of the entry's item loop. The gate could see neither half: the row was
green because `child.sh` does hold functions, and the entry carried that body with no row naming it.

This is the same defect the chain already lifted twice — the pre-screen's arm (#1183) and the worktree's (#1185) —
and the third site of the same entry. The row's owner was already right; what was wrong was that the body stood
somewhere else.

- **root cause** — the file the `item` row at order 4 names holds the supervision of a child but not the body that
  renders that child's package and prompt and then starts it, so the row's claim is unread against the tree and the
  entry carries a phase body beside its `progress` site.
- **red case** — `run#theWorkerArmIsTheChildsOwnBody`, red on the base: `the arm's body is a function of the file its
  row names: expected '1', got '0'` (`evidence/red-on-head.log`, 2026-12-05).
- **requirement** — `agent-issue-loop`, "The engine's phases are declared in a table": a phase's body lives in the
  file its row names, and the entry keeps only the `progress` site that reports it.
- **route** — `guidelines/Backlog.md` section 7a, "Running one item: the script, the child and the package", which is
  the section that hands that recipe to `guidelines/Backlog.recipes.md` section 7a.

## What changed

- `tools/loop/child.sh` — `worker_phase`, beside `run_child` (`child.sh:769`): the event file and the tool-result
  ledger the item's children are handed, the `WorkPackage` render to `work-package.md`, the
  `worker-reference.md`/`worker-prompt.md` renders with the same placeholder pairs, `worker_prompt_bound_check`, and
  `run_child` followed by the `step A --name worker` record. It emits no `progress` site, takes no edge of the
  entry's, and returns the child's own status.
- `tools/loop/run.sh` — the body becomes one call at the site that keeps `progress item` (`run.sh:979`,
  `run.sh:983`). The names the arms below it read (`worker_report`, `worker_exit`, `events_file`, `item_ledger`,
  `package`, `worker_prompt`, `fingerprint`, `change_path`, `change_readiness`, `started`, `continuation_too_wide`,
  `continuation_phases`) are left set by the arm, because bash assigns in the caller's shell.
- `tools/loop/layout.tsv` — `child.sh`'s row owns `worker_phase` and names the arm in its note. The bound (984) is
  unchanged: the file stands at 941 lines.
- `tools/loop/phases.tsv` — the `item` row at order 4 keeps `child.sh` and now declares what the arm reads
  (`issue_json item_change item_dir state`) and writes (`item_dir work-package.md worker-reference.md
  worker-prompt.md worker-report.md`).
- `tools/loop/shared.tsv` — `worker_phase` declared as `child.sh`'s and called by `run.sh`; `change_readiness_of`
  leaves the entry's reads with its only caller, and `loop_die`, `loop_state`, `measure_cmd` and `pre_gate` gain
  `child.sh` as a caller/reader because the arm now reads them.
- `tools/loop/tests/cases/run-8.sh` — `run#theWorkerArmIsTheChildsOwnBody`, entering the run at the arm with the
  suite's own stub child, and reading the declarations that keep the body where the row says it is.
- `tools/loop/tests/loop-case-index.sh` — the case dispatched.
- `tools/loop/tests/loop-mutations.sh` — 9.3's expression names `child.sh`, because the `run_child` line it mutates
  moved there; new record `1226.1` renames `worker_phase`, so the row names a body the file no longer defines.
- `openspec/changes/fix-the-worker-is-a-named-arm/specs/agent-issue-loop/spec.md` — the `phases.tsv` requirement
  MODIFIED: a fourth scenario, the run entering at the worker arm.

surface: 1 case added, 0 rewritten, 0 fixtures realigned — `tools/look.sh 'phases.tsv' --path tools/loop`.

## Scope: what this unit does not lift

The item's stated range also names the worker's own outside-write reading (`run.sh:1142-1173` at the base). That
region is not the child this unit's title names — it is the item arm's decision site, read after the child has
ended, and it is a separate unit of the chain the owner's 2026-12-05 split created. It stands where it was, unchanged,
at `run.sh:1085`, and this change touches no line of it.

## Blast radius and rollback

The entry loses 61 lines and gains 4 (three of comment, one of call); `child.sh` gains 77. Nothing else in the entry
moves: the arms below keep reading the same names and the `progress item` site is untouched. Behaviour is unchanged by
construction — the arm is the deleted region's own text, comments and indentation aside, which
`evidence/arm-vs-region.log` records — and the only semantic difference is that the region's statements stand one
indentation level shallower, inside the function. Rollback is the revert of the eight files.
