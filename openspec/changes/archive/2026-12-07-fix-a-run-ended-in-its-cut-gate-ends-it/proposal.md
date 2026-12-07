@@ -0,0 +1,40 @@
# Fix: a run ended inside its cut gate ends that gate and records the bound

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

**Observed.** On 2026-12-06 a round ended with its item recorded `cut` and `cutGate` **null** — no gate result at all —
while its `cut-gate.log` had stopped at the wave-start line: the gate `gate_the_kept_work` had started was still
running as the run exited, and the item's record named nothing about it
(`.pi/issue-loop/items/1170/cut-gate.log`, and `ps -eo pid,ppid,args` after the run ended showing
`tools/loop/tests/loop-selftest.sh --from-git …` chains with no run ancestor).

**The mechanism, in one sentence.** `tools/loop/run.sh:480` hands `on_exit` the child's group and the heartbeat and no
handle at all for the gate `gate_the_kept_work` started at `tools/loop/leftovers.sh:384`, so a signal that ends the run
cannot end that gate, and the `--cut-gate`/`--cut-gate-result` pair is composed only on the path where the gate
returned (`tools/loop/run.sh:2644-2649`) — the arm that writes the item on the interrupted path
(`tools/loop/run.sh:509-516`) carried no gate result, which is the null the record prints.

**What the item delivers.** `gate_the_kept_work` starts the gate under `set -m` and keeps its pgid in `cut_gate_pid`
(`tools/loop/leftovers.sh:379-390`, declared beside `$active_child` at `tools/loop/run.sh:456-461`); `on_exit` ends it
with `loop_end_group` (`tools/loop/run.sh:495-497`); and the interrupted arm names the bound and the log
(`tools/loop/run.sh:509-516`), so an item cut inside its gate records `cutGate: {result: bound, log: <item
dir>/cut-gate.log}` instead of nothing.

**The red test.** `run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound`
(`tools/loop/tests/cases/run-8.sh:1164`), red on the base commit `3213d6dca970feecbedf4b853c7d49357d61a35a` with this
tree's cases and that commit's `tools/loop/run.sh` and `tools/loop/leftovers.sh` in the engine — `evidence/red-on-head.log`:
`FAIL run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound`, *the gate the run started was still running after the run
that started it had gone*. Green with the fix — `evidence/cases-1.log`. The arm is falsified by
`tools/loop/tests/loop-mutations.sh` record `1266.1`, which removes the one call that ends the group:
`evidence/mutation-1266.1.log`, `RED 1266.1 … [28452 ms]` and `restore 1266.1 … green again`.

**Surface.** `tools/look.sh 'cut_gate_pid|cut_gate_log|gate_the_kept_work'` — 57 matches in 13 files (this change’s own three documents among them), of which the
engine's own text is three: the start and the wait (`leftovers.sh`), the handle and the two arms that read it
(`run.sh`), and the record (`loop-mutations.sh`). The rest are the layout table (row `leftovers.sh`), the shared-name
declaration (rows `cut_gate_log`, `gate_the_kept_work`) and archived changes that name the arm this one extends.

**What the guideline owes.** `guidelines/Backlog.recipes.md` section 7b states the cut gate and its record
("The work a cut keeps is gated before the item ends", the three guards, and the cases that pin it) and stated nothing
about how that gate ends when the run does. It carries the sentence this change adds, beside `885.1`.
--- /dev/null
