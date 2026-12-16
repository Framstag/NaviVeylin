# The whole suite, run by hand — attempted, not finished

**What was asked.** The change's own gate cannot measure this delta: it selects 689 of 689 cases and the gate ends a
step at `LOOP_GATE_STEP_MAX_SECONDS` (3 000 s) before the suite prints anything (item #1391, gate log in
`.pi/issue-loop/items/1391/`). The landing therefore owes one whole-suite run by hand, and this file records what that
run did.

**What happened.** `bash tools/loop/tests/loop-selftest.sh` (all 690 cases) was started on 2026-12-15 at about 20:14
local time on this tree, with the change applied. After **67 minutes** it had printed no summary and no failing case;
it was ended by hand at 21:21 and its repository lock (`.pi/tmp/.loop-selftest.lock`) cleared. The run is therefore
recorded as **not finished**, not as green and not as red.

**What was measured instead, and is quoted below as the change's evidence.**

| selection | cases | result | seconds | log |
|---|---|---|---|---|
| `--group gate` | 49 | 49 passed | 21.02 s | `evidence/group-gate.log` |
| `--group driver` | 80 | 80 passed | 36.13 s | `evidence/group-driver.log` |
| `--case gate#aStepsUnnamedRedIsPairedByItsLine` | 1 | passed | 1 s | `evidence/green-unnamed-red.log` |
| `--only 1391.1` (mutation) | 1 record | red when mutated, restore green | 3.4 s | `evidence/mutation-1391.0.log` |

The two groups are the ones the delta touches: `gate` holds the case this change adds, `driver` holds the two rules a
grown engine file owes (`#noEngineFileExceedsItsBound`, `#anOwnedFunctionIsInItsOwnersFile`), both green.

**Why this is the honest record and not a waiver.** A waiver would say the suite was contention and subtract it. This
run is the same cost that blocks the loop's own gate on every engine item at this base — three items share it (#943,
#945, #1391) and the ceiling has been raised for it once already (1 800 → 3 000 s on 2026-12-10). The condition is
owned by #1399 (a one-row index edit owes all 689 cases) and #1398 (the suite prices 367 of its 689 cases, so its own
projection is read against a seventh of the set). Until one of them lands, an engine delta cannot produce a whole-suite
number inside a bound, by hand or by gate — and stating that in the record is the only alternative to inventing one.
