@@ -0,0 +1,105 @@
# Design — a run ended inside its cut gate ends that gate and records the bound

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Root cause

The gate a cut runs on the work it keeps is a **foreground** subshell of the run:

```
cut_gate_log="$dir/cut-gate.log"
( cd "$LOOP_WORKTREE" && timeout "$bound" bash -c "$LOOP_GATE_CMD" ) > "$cut_gate_log" 2>&1
case "$?" in 0) … 124) bound ;; *) failed ;; esac
```

(`tools/loop/leftovers.sh:379-380` before this change). Two consequences, both measured:

1. `on_exit` (`tools/loop/run.sh:480`) holds `$active_child` and `$active_hb` and **no handle for that gate**, so the
   signal path has nothing to end: the gate is not the child's group (the child has already ended — this is the cut
   arm) and it is not the heartbeat.
2. A trapped signal is *deferred* while a foreground command runs. Probed on this host: a script that traps `TERM` and
   then runs `( sleep 20 )` in the foreground runs the trap **after** the child returns — the probe printed `READY`
   immediately and `TRAP-RAN` 20 s later (`evidence/probe-foreground-trap.sh`/`evidence/probe-foreground-trap-run.sh`). So a run signalled inside its gate does
   not leave on its `TERM` at all; the harness's grace expires and the `SIGKILL` that follows cannot be trapped, which
   is exactly the record the item was filed from: the run gone, the gate alive, `cutGate` null.

The `--cut-gate` pair is composed on the path where the gate returned (`tools/loop/run.sh:2644-2649`), and the arm that
writes the item on the interrupted path (`tools/loop/run.sh:509-516`) composed neither.

## The single fix

The gate becomes a job of the run's own shell, in a process group of its own, and the run keeps its pgid in a variable
beside `$active_child`:

```
  set -m
  ( cd "$LOOP_WORKTREE" && timeout "$bound" bash -c "$LOOP_GATE_CMD" ) > "$cut_gate_log" 2>&1 &
  cut_gate_pid=$!
  set +m
  wait "$cut_gate_pid"
  cut_gate_status=$?
  cut_gate_pid=""
```

(`tools/loop/leftovers.sh:379-390`). `wait` is interruptible, so the run's trap runs while it waits, and `on_exit` ends
the group with the function that already does it for a child (`loop_end_group`, `tools/loop/lib.sh:967`):

```
  if [ -n "$cut_gate_pid" ]; then
    loop_end_group "$cut_gate_pid"
    cut_gate_pid=""
  fi
```

(`tools/loop/run.sh:495-497`) — before the item is written, so no gate is left writing a log the next run replaces. The
interrupted arm then names the bound and the log it was reading:

```
      ended_args=(--result blocked --note "interrupted by a signal")
      if [ -n "$cut_gate_log" ]; then
        ended_args+=(--cut-gate "$cut_gate_log" --cut-gate-result bound)
      fi
      loop_state done "$in_progress" "${ended_args[@]}" >&2 || true
```

(`tools/loop/run.sh:509-516`). `bound` is the result the run's own end stands to the gate: the gate did not answer, and
the field's three values already name that case (`state.sh:809-812`).

## Blast radius

- `tools/loop/leftovers.sh` — the four lines that started the gate become nine; `set -m`/`set +m` and `$!` are the
  pattern `run.sh` already uses for a child (`run_child`), so a second process-group idiom is not added to the engine.
- `tools/loop/run.sh` — the handle declared beside `$active_child`, one `loop_end_group` call in `on_exit`, and the two
  arguments the interrupted record already had a field for. No value, no arm and no label changes on any path that does
  not end inside the gate.
- `tools/loop/tests/cases/run-8.sh` — one case added (`run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound`), which
  reads the run's own pid from the record it wrote (`run.ownerPid`) rather than signalling the subshell the case
  started, then gives it the harness's grace and the untrappable kill.
- `tools/loop/tests/loop-case-index.sh` — its dispatch row.
- `tools/loop/tests/loop-mutations.sh` — record `1266.1`, the one call that ends the group.
- `guidelines/Backlog.recipes.md` section 7b — the paragraph that states the cut gate now states how it ends.

## Rollback

Revert the three engine hunks; the gate returns to a foreground command and the item records no result again. The case
is the guard: it reds on that tree, so a rollback is a red case and not a silence.

## Alternatives the evidence eliminated

- **Ending the gate from the outside** (the harness, or a `pkill` over the change root). The run's own record is the
  only place a result can be written, and that record is written by the process that took the signal. An outside hand
  leaves the null the item was filed about, and the case's own reading of `ps` shows the gate surviving it.
- **Keeping the foreground command and relying on the trap.** Measured: the trap runs only after the foreground command
  returns — 20 s of a 20 s child in the probe above, `LOOP_GATE_STEP_MAX_SECONDS` in the real arm. A run cannot end
  inside its gate that way, which is why the incident ended with `SIGKILL` and no record.
- **A `trap` inside the gate subshell.** The gate does not know the run ended, and the case's gate stub is the profile's
  own command: a rule the gate must obey is a rule every project's gate would have to obey.
- **Recording `failed` instead of `bound`.** `failed` claims the gate answered and reddened; nothing was measured. The
  field already carries `bound` for a gate that was ended rather than answered (`state.sh:809-812`).

## The owning guideline section

`guidelines/Backlog.recipes.md` section 7b "What an item costs, and the bounds on it" owns the cut gate: "**The work a cut keeps
is gated before the item ends** (issue #885)" states the arm, the record, the three guards that keep it honest and the
case and mutation that pin it. It stated nothing about the run's own end of that gate, so the diff adds one paragraph
there, beside `885.1`, naming this case and this record.
--- /dev/null
