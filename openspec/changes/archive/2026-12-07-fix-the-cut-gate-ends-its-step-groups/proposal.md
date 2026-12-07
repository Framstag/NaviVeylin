# Proposal — the cut gate ends the step groups it started

## Why

**Observed.** `gate_the_kept_work` bounds the gate a cut holds with one `timeout` over `bash -c`
(`tools/loop/leftovers.sh:379`), while every step the gate starts runs under `set -m` in a process group of its own
(`tools/loop/gate.sh:722`). The gate's only trap is `trap 'gate_release_tally; rm -rf "$gate_tmp"' EXIT`
(`tools/loop/gate.sh:555`): it names its tally and its temp tree and never the groups `start_step` created, although
`wave_wait` ends exactly those groups one at a time at their own bound (`tools/loop/gate.sh:765`, `loop_end_group`,
`tools/loop/lib.sh:959`). A gate ended at the cut's bound — or by the run that started it — therefore releases its
lock and its temp tree and leaves every step it started running, reparented to the user manager, where each keeps a
core and the kept worktree.

**Measured.** `timeout 1 bash -c 'set -m; sleep 987654 & wait'` exits 124 with the `sleep` still standing and
reparented (`ps -eo pid,ppid,pgid,args` showed `3777980 3619712 3777980 sleep 987654`), so the group signal a
`timeout` sends reaches the gate shell and not the step; and
`timeout 1 bash -c 'trap "echo EXIT-TRAP-RAN" EXIT; sleep 987655'` printed `EXIT-TRAP-RAN` and exited 124, so a shell
`timeout` TERMs does run its EXIT trap — that is the seam this change uses.

**The mechanism, as the tree stands today.** The step's group is `st_pid[i]=$!` under `set -m`
(`tools/loop/gate.sh:722-725`), and the only two places that end such a group are `wave_wait` at the step's own bound
(`tools/loop/gate.sh:765`) and `finish_step`'s pid fallback (`tools/loop/gate.sh:795`); both run inside a gate that is
still alive. Nothing in the exit path reads `st_pid` at all, so an end that arrives from outside the gate — the cut
arm's `timeout`, or the run ending the child that started it — takes the gate's shell, which runs the EXIT trap, and
leaves every group standing.

**Evidence.** The red case `gate#aGateEndedAtItsBoundEndsTheStepGroups` on the tree without this fix: one case run,
one failure, three processes still standing in the tree the gate measured —
`no process of the step outlives the gate that started it: 1911996 1911998 1912002 : expected '0', got '3'`
(`.pi/issue-loop/items/1265/case-red.log`, 2026-12-07T14:56:45+01:00). With the fix the same case passes
(`case-green.log`, 2026-12-07T14:56:28+01:00).

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

That section's own words state the cut arm's gate and the clock it runs under; its rule that an item's ceiling keeps
the item finite is what makes a gate ended at that clock an end the steps must share.

## What changes

- `tools/loop/gate.sh`: the exit path becomes `gate_end_steps` + `gate_end_on_exit` — every slot's group is ended with
  `loop_end_group`, and only then is the tally released and the temp tree removed.
- `tools/loop/tests/cases/gate.sh` and `tools/loop/tests/loop-case-index.sh`: the red case, registered in the `gate`
  group's case list.

Surface: 1 case added, 0 rewritten, 0 fixtures realigned — the engine's own exit path plus its one case
(`tools/look.sh 'gate_end_on_exit'` names `tools/loop/gate.sh` and the case; `loop-selftest.sh --case
gate#aGateEndedAtItsBoundEndsTheStepGroups` is the whole of what asserts it).

## Why one change

One root cause, one fix, one case: the exit path names no group, and the fix names every group. No alternative
mechanism explains the symptom — the `timeout` does reach the gate shell (measured above), so a second signal layer
in `leftovers.sh` would be a second way to do what the gate's own trap already does.
