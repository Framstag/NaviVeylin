# The empty answer's arm is `child.sh`'s own body, and the entry keeps its site

- LOOP-ROUTE: guidelines/Backlog.md §7

## Why

`tools/loop/phases.tsv:31` — the `item` row at order 6 — has named `child.sh` as the owner of the phase that asks a
change child once more when it exited 0 and wrote none of the lines the run reads (issue #970) since #1183, and
`driver#anOwnedFunctionIsInItsOwnersFile` reads that column against the file's own functions. The row named the right
file and the body stood somewhere else: the whole arm — the comment that argues it, the three guards
(`worker_exit`, `worker_write_decides`, the `LOOP_RETRY_MAX` budget), the tree reading that separates this silence from
the empty tree #752 retries, the continuation prompt rendered as `worker-prompt-retry.md`, the
`change-not-answer-retry` emit and the `step A --name worker-answer-retry` record — was `tools/loop/run.sh:1054-1125`
of the run's base `1a2ad0dd9f95955f3beb78a01ddf7d36c48271c2`, inside the entry's item loop. Neither half was readable
from the other: the row passed because `child.sh` does hold functions, and the entry carried a phase body with no row
able to find it.

This is the fourth arm of the same chain the entry has been shedding — the pre-screen's (#1183), the worktree's
(#1185), the worker's (#1226) and the continuation's (#1227) — and it is the one the item's own retry hands the phase
to. One mechanism explains it: a phase the table already assigns is still performed by the entry, so the row's claim
is unread against the tree.

- **root cause** — `phases.tsv:31` names `child.sh` for the `item` row at order 6, and the body that composes the
  second asking, renders its prompt, starts the child and records the step stood in `run.sh:1054-1125`.
- **red case** — none of this unit's own: the case that drives the arm
  (`run#theEmptyAnswerArmIsTheChildsOwnBody`), its entry in the suite's case list, the `pi` fixture's `*retry*` role
  and the spec delta are #1233's, and the work package's "Not this unit" says so. What falsifies the lift is mutation
  `970.1` — the one record that must follow its guard into the new file — and it is red on the moved body and green
  again on the restore (`evidence/mutation-970.1.log`).
- **requirement** — `agent-issue-loop`, "The engine's phases are declared in a table": a phase's body lives in the
  file its row names, and the entry keeps only the sites that report it. The requirement is not restated as a delta —
  see below.

## What changes

- `tools/loop/child.sh` — two bodies beside `continuation_phase` (`child.sh:901`), split where the base arm already
  splits:
  - `empty_answer_prep` (`child.sh:929`) — the arm's comment, the tree reading (`worktree.sh head` against `base`,
    then the worktree's own status), the three guards, the entry of `LOOP_RETRY_MAX` the retry spends, the
    `worker-continuation.md` render into `worker-prompt-retry.md` with `PATCH=none`, and the
    `change-not-answer-retry` emit. It leaves `empty_answer_ask` at `1` when the silence is asked once more and `0`
    when it is not, which is the one edge the two bodies need between them.
  - `empty_answer_phase` (`child.sh:992`) — `run_child` into `worker-report-retry.md`, the three names the outcome
    arms below read (`worker_report`, `worker_prompt`, `worker_exit`), the reading of the project tree the child left
    (`worker_write_note`, `worker_write_attributed`, `worker_write_decides`), and the
    `step A --name worker-answer-retry` record with its byte counts. It returns `0` where there is nothing to ask.
- `tools/loop/run.sh` — the base's `:1054-1125` becomes `:1054-1062`: the comment naming the owner, the call to
  `empty_answer_prep` (`run.sh:1058`), and — inside one `if` on `empty_answer_ask` — the `progress item` site the
  table reads at order 6 (`run.sh:1060`) and the call to `empty_answer_phase` (`run.sh:1061`). The gate-report aliases
  at `run.sh:1066-1071` name the same three variables as before, so the arms below them read the retry's answer
  exactly where they read the first child's.
- `tools/loop/layout.tsv:21` — `child.sh`'s `owns` cell gains `empty_answer_prep` and `empty_answer_phase`, after the
  worker arm they sit beside; the bound stays at `1293` (the file is 1114 lines, inside the number #1227 already
  argued for) and the note is unchanged, because what moved is a function and not the file's shape.
- `tools/loop/shared.tsv` — `empty_answer_prep` (`:48`) and `empty_answer_phase` (`:47`) declared `child.sh` →
  `run.sh`; `retry_max` (`:170`) and `retry_spent_child_start` (`:171`) declared `run.sh` → `child.sh`, because the
  bodies read the entry's own column-0 values; `child.sh` added to the readers of `change_answered` (`:24`) and
  `outside_write_decides` (`:139`), which the bodies call.
- `tools/loop/tests/loop-mutations.sh:1316` — `970.1`'s file becomes `tools/loop/child.sh`, because the guard line its
  expression mutates moved there. Without the retarget its `sed` anchor names a line no file holds and the record
  reports a mutation that never landed.

surface: 0 cases added, 0 rewritten, 0 fixtures realigned — `tools/look.sh 'empty_answer' --path tools/loop`.

## Spec delta: none, and why

The requirement's sentence is "a phase's body lives in the file its row names", and the row already said `child.sh`:
the lift makes the tree agree with a declaration that was there, so a delta would merge no sentence the tree does not
already carry. The scenario and the case that measure the arm are #1233's, which is blocked by this unit, and a delta
written here would be the one #1233 then rewrites — the collision the work package records. So this change states no
delta and sets `skip_specs: true`.

## Not closed here

- The case, the `pi` fixture's `*retry*` role, `tests/loop-case-index.sh`, the `agent-issue-loop` scenario and
  mutation `1228.1` are #1233's, exactly as the work package's "Not this unit" assigns them. In particular `1228.1`
  is not written here, and no record is written under `1232.1`, which is the name a run on 2026-12-05 wrote and then
  measured red twice for one case.
- The gate section that follows the arm (`tail_after_gate` and the outside-write reading) is a later unit of the same
  chain and stands where it was, unchanged.
