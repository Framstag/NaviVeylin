# Design — the cut gate ends the step groups it started

## Root cause

`tools/loop/gate.sh:555` — the gate's one EXIT trap names the tally and `$gate_tmp` and never `st_pid`, so the groups
`start_step` created (`set -m`, `tools/loop/gate.sh:722-725`) are ended only by `wave_wait` at a step's own bound
(`tools/loop/gate.sh:765`) or by `finish_step`'s pid fallback (`tools/loop/gate.sh:795`), both of which run inside a
gate that is still alive. An end that arrives from outside the gate — `gate_the_kept_work`'s `timeout`
(`tools/loop/leftovers.sh:379`), or the run ending the child that started it — reaches the gate's shell, which runs
its EXIT trap, and leaves every step group running.

## The fix

One exit function, in place of the trap's one line:

```sh
gate_end_steps() {
  local slot
  declare -p st_pid >/dev/null 2>&1 || return 0
  for slot in "${!st_pid[@]}"; do
    [ -n "${st_pid[slot]}" ] || continue
    loop_end_group "${st_pid[slot]}"
  done
}
gate_end_on_exit() {
  gate_end_steps
  gate_release_tally
  rm -rf "$gate_tmp"
}
trap gate_end_on_exit EXIT
```

Three things it keeps:

- **The same ending a step at its own bound gets.** `loop_end_group` (`tools/loop/lib.sh:959`) is what `wave_wait`
  calls: `SIGTERM` to the group so a member's own trap still runs, a five-second grace, then `SIGKILL` for what is
  left. A gate ended from outside now ends its steps the way a gate that outlived one already did.
- **The order the trap already had.** Groups first, then `gate_release_tally`, then `rm -rf "$gate_tmp"`: a step
  cannot still be writing into the tally directory after the lock that names it is gone.
- **No new name for an exit that measured nothing.** The slot arrays are declared below the trap
  (`tools/loop/gate.sh:674`), after the refusals that print a plan and measure nothing, and the script runs under
  `set -uo pipefail`: `declare -p st_pid` is the guard that keeps an early exit from reading an unset name.

## Blast radius

Two functions and one `trap` line in `tools/loop/gate.sh`; every other reader of `st_pid` is untouched. A gate that
ends normally reaches the same trap and re-sends `SIGTERM` to groups that are already gone, which `loop_end_group`
answers with an immediate `return 0` — the cost is one failed `kill` per slot.

## Rollback

Revert the one hunk: `git checkout` of the file is refused to an unattended child, so the revert is the trap line
back to `trap 'gate_release_tally; rm -rf "$gate_tmp"' EXIT` and the two functions deleted. Nothing else in the tree
reads them.

## Alternatives the evidence eliminated

- **A second bound in `leftovers.sh`** — a `timeout --kill-after` or a `setsid` around the gate. Ruled out by the
  measurement: the signal a `timeout` sends does reach the gate's shell and does run its EXIT trap. The seam is on
  the gate's side, so a second signal layer would leave the same trap and the same leak.
- **A `pkill -P` sweep from the caller** — `leftovers.sh` holds the gate's pid, not the groups `start_step` gave the
  steps, and a descendant that called `setsid` is in no group of the gate's at all (the reason
  `loop_end_group` exists at `tools/loop/lib.sh:959` rather than a bare `kill -TERM`).
- **Waiting for the steps at exit instead of ending them** — a gate ended at the cut's bound has no time left to
  wait in; the cut's clock is what ended it.

## The proof

- `gate#aGateEndedAtItsBoundEndsTheStepGroups` (`tools/loop/tests/cases/gate.sh`) — a gate whose step starts a worker
  and waits on it, ended by `timeout 5` exactly as `gate_the_kept_work` ends one; no process of the step may survive
  the gate, and the step's own shell must be gone.
- Red without the fix: `1 of 1 cases failed`, three processes standing
  (`no process of the step outlives the gate that started it: 1911996 1911998 1912002 : expected '0', got '3'`).
- Green with it: `PASS gate#aGateEndedAtItsBoundEndsTheStepGroups`.
