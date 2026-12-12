# Tasks — #1172, the tick picks among ready items

## 1. The core verb (`tools/loop/core/`)

- [x] 1.1 `Tick.java` answers the three conditions in their stated order — the bound on work in flight, readiness over
      `.live[].lock`, then the first ready item in queue order — and prints one JSON document. Verification: a direct
      call on a three-item state, `loop_core tick --state <f> --in-flight-max 0 --open-prs 0`, answers
      `{"decision":"start",...,"item":21,...}`; with 21's `.live[].lock` written it answers 22.
- [x] 1.2 `LoopCore.dispatch` gains its arm and `usage()` its line — a verb that neither carried is a verb no caller
      can reach. Verification: `loop_core --help` lists `tick`, and the unknown-verb refusal still names an unknown one.
- [x] 1.3 the two fields an ended run left unused in `Budget.Request` are removed rather than left dead: the tick's
      figures are the tick's. Verification: `javac --release 17` over `tools/loop/core/*.java` is clean (the compile
      every `loop_core` call makes).

## 2. The verb in the shell (`tools/loop/state.sh`)

- [x] 2.1 `cmd_next`'s body becomes `cmd_next_head` and `cmd_next` is its one-line wrapper, so the budget's five
      conditions have one home and `next` keeps its behaviour. Verification: `state#` cases that drive `next` pass
      unchanged.
- [x] 2.2 `tick` asks the budget first, then the two figures — `LOOP_MAX_IN_FLIGHT` and `loop_open_prs` (which reads
      `LOOP_OPEN_PRS_CMD`, counts none when it cannot answer, and says so) — and exits 3 with the core's sentence when
      the answer is a stop. Verification: `run#oneItemOrderIsFixed`, its three `tick` blocks.
- [x] 2.3 `usage` in the script's own header names `tick` beside `next`. Verification: `state.sh --help` prints it.

## 3. The item loop (`tools/loop/run.sh`)

- [x] 3.1 the item loop asks `loop_state tick` instead of `loop_state next`; nothing else about the loop changes.
      Verification: `run#oneItemOrderIsFixed` — the run still starts exactly three processes for one item, in order,
      and the tick is what it asks (`run.sh:979`).

## 4. The profile (`tools/loop/loop.conf`)

- [x] 4.1 `LOOP_MAX_IN_FLIGHT=4` records the ceiling, `LOOP_OPEN_PRS_CMD` names the project's own count. Verification:
      `run#oneItemOrderIsFixed` passes both figures explicitly; a full run reads the note of a count it could not take
      and works anyway.

## 5. The case (`tools/loop/tests/cases/run-1.sh`)

- [x] 5.1 `run#oneItemOrderIsFixed` keeps its process-order assertions and gains the tick's: 21 skipped when held, a
      stop when all three are held, a stop naming `LOOP_MAX_IN_FLIGHT` at the bound. Its `# files:` line gains
      `tools/loop/state.sh`. Verification: `tools/loop/tests/loop-selftest.sh --case run#oneItemOrderIsFixed`.
- [x] 5.2 the case is red before the tick lands: with the readiness condition reverted the case fails at the second
      `tick` assertion, and green again once restored. Evidence: `evidence/red-readiness-reverted.xml`,
      `evidence/green-tick.xml`.

## 6. The change and its gate

- [x] 6.1 `tools/loop/evidence-check.sh openspec/changes/fix-the-tick-picks-among-ready-items --root .` reports no
      finding.
- [x] 6.2 the delta is archived with `openspec archive --yes`, and the project's gate (`./tools/loop/gate.sh`) runs
      once on the archived tree; its `LOOP-GATE:` line is the evidence the item carries.
