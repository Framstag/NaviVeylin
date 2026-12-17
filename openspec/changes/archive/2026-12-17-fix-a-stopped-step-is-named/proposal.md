# Proposal — a step that is stopped is named while it is stopped, not at its bound

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

**Root cause.** The gate's wave poll — `wave_wait()`, `tools/loop/gate.sh:843-890` on the base
`5a8b120be72dff853fb1d63b035132c4d2635aea` — ends a slot on three conditions and nothing else: the step wrote its own
status file (`:866`), the slot already overran (`:870`), or the slot's clock reached `step_max` (`:874`). A step that is
**stopped** rather than slow satisfies none of the three until its bound: it is alive, so its status file is never
written; it has not overrun; and its clock is still short of `step_max`. The poll therefore spins `sleep 0.1`
(`:883`) with no console line, no log line and no state change, for up to `LOOP_GATE_STEP_MAX_SECONDS` (1 800 s by
default) — and then the bound fires and the step is reported as an **overrun**, which is a different fact.

**Evidence, verified against the tree (issue #948).** `tools/look.sh 'overran its bound' --path tools/loop/gate.sh`
finds the overrun line at `tools/loop/gate.sh:926` and the arm that produces it at `:874-879`, and
`tools/look.sh 'done_all' --path tools/loop/gate.sh` finds the three arms at `:866`, `:870`, `:874` and the `sleep 0.1`
at `:883` — the poll has no arm for a process that is not running. What that costs was measured on 2026-11-16 in
`tools/loop/gate.sh --base-red` of the run started 12:14:49Z: the step
`tools/tests/check-dex-gate-graph-selftest.sh` entered state `T` at 13:03:30Z and its log line was written then; the
base-red log stayed at 193 458 B — checked at 13:30Z and again at 13:32Z — until 13:33:31Z, when the bound fired
(`gate: tools/tests/check-dex-gate-graph-selftest.sh — 1800s — the step overran its bound of 1800s and was ended`),
after which 42, 54 and 59 steps drained inside two minutes. Thirty silent minutes were the whole cost of the
incident, and the record it left is wrong: an overrun is the step's own fault in the tally (`rc=124`, a
`LOOP-BASERED-STEP:…|1` line), so that run's `run.baseRed` carried a step as red although it never failed, and the
report then subtracted a red that no case backs. Nothing in the tree names a stopped step: a case that asserts the
line does not exist (`tools/look.sh 'is stopped, not running' --path tools/loop/tests` prints `0 matches in 0 files`
on the base).

**The red test.** `gate#aStoppedStepIsNamedBeforeItsBound` in `tools/loop/tests/cases/gate.sh` drives the real gate
against a throwaway repository whose one suite stops itself (`kill -STOP "$$"`) under a 10 s bound, and asserts that the
gate's console carries **one** line naming the stopped state before the bound fires, and that the bound still ends the
step. On the base the poll prints nothing for that step until the bound: the run is red with the count the line's
absence produces (`tests=1 failures=1`, `evidence/red-on-HEAD.xml`), and green once the arm exists
(`evidence/after-change.xml`).

**The owning capability and the owning section.** The capability is `agent-issue-loop`
(`openspec/specs/agent-issue-loop/spec.md`), whose requirement *A gate step is bounded, and the step that overran is
named* is the one this delta extends; the guideline section is section 7b of `guidelines/Backlog.recipes.md`, whose
bound paragraph (`guidelines/Backlog.recipes.md:1091-1102` on the base) records the bound, the two clocks, and why a
bound belongs to the engine.

## What Changes

- `tools/loop/gate.sh` — one arm in `wave_wait()`, after the bound's arm and before `done_all=0`, and the small
  `proc_group_stopped` reader it uses: a step whose group holds a process in state `T` is named **once** on the console
  and in the gate log, and the bound still ends it. Nothing else about the poll changes.
- `tools/loop/tests/cases/gate.sh` — one case, `gate#aStoppedStepIsNamedBeforeItsBound`, declared in the file's own
  set and asserted against the real gate.
- `tools/loop/tests/loop-case-index.sh` — one dispatch arm for that case.
- `tools/loop/tests/loop-mutations.sh` — one record (`948.1`) that removes the state read, so the case is proven able
  to fail.
- `tools/loop/layout.tsv` — the three bounds the growth moves (`gate.sh`, `tests/cases/gate.sh`,
  `tests/loop-case-index.sh`), each with its reason beside it, and `proc_group_stopped` added to `gate.sh`'s `owns`
  cell.
- `guidelines/Backlog.recipes.md` section 7b — one paragraph recording the incident, the arm's line and the fact
  that the bound is still the only authority over a step's clock.

surface: 1 case added, 1 dispatch arm, 1 mutation record, 3 layout bounds raised and 1 owns cell extended, 1
guideline paragraph, 1 spec requirement — `./tools/look.sh 'LOOP_GATE_STEP_MAX_SECONDS|overran its bound|step_max'
--files` printed 133 matches in 55 files, and the rule's own holders are `tools/loop/gate.sh`,
`tools/loop/tests/cases/gate.sh`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`,
`tools/loop/layout.tsv`, `guidelines/Backlog.recipes.md` and `openspec/specs/agent-issue-loop/spec.md`.

## Impact

- No behaviour changes for a step that is running: the arm scans `/proc` for the group's state at most once a second
  per slot that has not been named yet, and prints once per stopped step.
- A stopped step still ends at its bound, is still counted an error, and is still named as the overrun it is — the new
  line is printed *before* that, so an operator can tell tonight's freeze from a genuine suite timeout.
- Platform: `/proc` is read; every host this loop runs on is Linux (`tools/loop/gate.sh` already reads process state
  through `kill -0` and `kill -s 0 -- -<pgid>`), and a `/proc` that cannot be read leaves the state empty, which
  names nothing and behaves exactly as the base does.
