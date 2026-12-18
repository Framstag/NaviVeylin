<!-- reconstructed: 2026-12-18 from issue #1457, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A red gate ends the item while a reviewer's refusal buys a rework round, so a finished change with one structural error is blocked instead of repaired

## Why

- **Observed** ✗: the engine has a repair round and gives it to the wrong refusal. A reviewer's `VERDICT: FAIL` buys a bounded rework round — fresh child, findings as its prompt, its own bounds and record (`review_extra_rounds`, `worker-rework`, prompt `round2`). A gate's red buys nothing: the tail reads the gate line, writes `LOOP-VERDICT: blocked`, the branch is kept, the item ends.

- **Evidence** ⊨: 2026-12-18 — #1427 `gate tests=320 failures=0 errors=1` after 592 s, one guideline rule with no `doc-routes.json` row (a check that takes 4 s); #1429 `tests=470 failures=0 errors=…` after 1 861 s; #943 blocked after 2 556 s and two earlier attempts. Three finished changes, ~1.9 h of the run, one structural error each, zero landings.

- **Mechanism** ⊨: the gate is the one refusal that names its own repair in machine-readable form — `gate tests=320 failures=0 error=1 (…, failing: tools/check-doc-routes.sh)` — and nothing in `run.sh` reads that list as work. The tail's verdict rules (`run#aRedGateIsBlockedByTheTail`, `run#aCloseOverARedGateIsWaivedOrBlocked`, `run#claimedGateWithoutEvidenceIsBlocked`) pin today's behaviour: an o

- **The change**: `openspec/changes/a-red-gate-earns-one-repair-round/` — a red gate on the item's own paths earns one repair round (recorded count), the child is handed the failing steps and repairs only those, the re-run measures the failing steps alone, a second red on the same step blocks, and the base-red waiver is untouched. Four scenarios with their cases.

- **Relationship to #1433** ⊨: #1433 prevents the common case (the writer runs the cheap checks before it reports); this one recovers when it still happens. Prevent and repair are different mechanisms and both are wanted — the recovery is what turns today's three blocks into three landings.

- **What it does not touch** ⊨: the reviewer's rounds, the base-red measurement and its waiver, the tail's rules for a red it cannot attribute to the item, and the refusal streak.
<!-- fingerprint: 747f2c337bbd464b85a60fc77af559c2bffc7b3525bac121a388732be76b42a6 -->
<!-- tier: b -->
<!-- change: a-red-gate-earns-one-repair-round -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1457 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-red-gate-earns-one-repair-round`.
