# Proposal — a blocked item records its reason

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why

**Observed ✗.** The 2026-12-20 run blocked five items and recorded a reason for two: #1534 and #1452 carry
`child-blocked`, while #1434, #1491 and #1495 carry no `stopReason`, although each item's note holds the refusal
`loop: branch fix/issue-1491-… carries work the base does not`. `report.sh` and `state.sh show` classify by
`stopReason`, so the table prints `-` for three of the five.

**Root cause, one sentence.** The refused-start blocked arm wrote
`loop_state done "$issue" --result blocked --verdict blocked --note "$start_out"` (now `tools/loop/worktree-arm.sh:227`)
without `--stop-reason`, although the refusal was in hand; the same omission was on the other direct blocked writes at
`tools/loop/worktree-arm.sh:109` (host memory floor), `:131` (tracker unreadable), `:313`
and `tools/loop/run.sh:846` (dirty kept-worktree leftovers), and the state's closed vocabulary had no class for the
refusal shapes a start raises.

**The red test, on base `3f78540236ce953c8e6256b18b7938b44a5ee88f`.** The new case
`state#aBlockedItemRecordsItsReason` in `tools/loop/tests/cases/state.sh` fails on the base
(`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`, 2026-12-30T15:55:11Z; tests=1 failures=1): the arm records
no stop class and the helper that maps the refusal's shape does not exist. The helper and the arm's `--stop-reason`
are absent there, so the case is red on it. This run rebased the branch onto
`11fa65d519c1c08bcbc01f5d3f2a92bd82ba048a`, and both are still absent on that base (`evidence/base-absence.log`).

```
FAIL state#aBlockedItemRecordsItsReason
  a branch the base does not carry is classed branch-carries-work: 'branch-carries-work	loop: branch fix/issue-1491-x' not found in: _: Zeile 7: block_stop_class_for_refusal: Kommando nicht gefunden
```

**Owning requirement.** `agent-issue-loop` — "A block records the mechanism that stopped it", in
`specs/agent-issue-loop/spec.md` of this change.

**Owning guideline section.** `guidelines/Backlog.recipes.md` section 7e "Leftovers, the report and the queue" —
states the class vocabulary the report totals by and the direct blocked arm's new classes.

## Surface

surface: 1 case added, 4 direct blocked writes classified, 3 vocabulary classes added —
`tools/look.sh 'loop_state done .*result blocked' --path tools/loop` → `LOOK: 7 matches in 3 files` (6 engine writes
in 3 files plus one mutation record).

## What changes

1. **`tools/loop/worktree-arm.sh`** — `block_stop_class_for_refusal` maps the refusal's shape onto the vocabulary
   (`branch-carries-work`, `base-moved`, `gate-red`, `uncommitted`, else `refused`); the refused-start arm
   (`:206`) passes `--stop-reason` and records an unrecognised refusal's first clause as its note. The other direct
   blocked writes pass their existing classes (`bound`, `unanswered`, `uncommitted`).
2. **`tools/loop/run.sh`** — the kept-worktree blocked write (`:846`) passes `--stop-reason uncommitted`.
3. **`tools/loop/state-item.sh`** — the closed vocabulary and its usage error accept `branch-carries-work`,
   `base-moved` and `gate-red`.
4. **`tools/loop/tests/cases/state.sh`**, **`tools/loop/tests/loop-case-index.sh`** — add and index
   `state#aBlockedItemRecordsItsReason`.
5. **`guidelines/Backlog.recipes.md`** section 7e — name the classes and the direct arm beside the classifier paragraph.

## Not

Widening the report to print the note. The note is prose for a person; `stopReason` is the field every other
surface already reads.
