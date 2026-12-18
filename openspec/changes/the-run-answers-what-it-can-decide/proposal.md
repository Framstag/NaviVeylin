<!-- reconstructed: 2026-12-18 from issue #1387, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The run counts the decisions its own rule settles and answers none

## Why

- **Observed** ✗: a run refuses to start while more than `LOOP_MAX_DECISIONS_DEFAULT` items carry the decision label, and it answers none of them, although the rule that would settle some shipped and nothing invokes it.
- **Evidence** ⊨: measured 2026-12-15 — `tools/issues/decisions.sh --count` reports 17 against `LOOP_MAX_DECISIONS_DEFAULT=10` (`loop.conf:20`, counted at `run.sh:779`); `grep -rn "tools/issues/answer.sh\|tools/issues/decision-sheet-check.sh\|answer-decision" tools/loop/` returns two comments in `prescreen.sh` about a person's answer and no call; `loop.conf:942-947` declares no answering role.
- **Why** ⊨: the queue is counted and never drained, so a bound built to stop work twice — once as the killed child, once as a run that may not start (#788) — still stops every start.
- **What lands** ⊨: a pre-screen pass that reads each open decision's sheet, runs `tools/issues/decision-sheet-check.sh`, and on `fires` answers through `tools/issues/answer.sh --recommended` with the checker's `row:` lines in the record; the cap counts what is left after it.
- **Related** ⊨: #1358 (epic, lever 'shrink what a person must still decide'), #1369, #1370, #961; the rule itself is #1165/#1208/#1180/#1239.
<!-- fingerprint: 84871f2c19fb5094d2e88d032bceee54fe504ba954f33b55cc487418f0024b3f -->
<!-- tier: b -->
<!-- change: the-run-answers-what-it-can-decide -->

<!-- prio: band=p3 score=3 sev=1 reach=1 conf=2 occ=1 basis=b483e3836f7147f89def0870365c1fe84b065ffadecc204bf6595330cd93ed3c at=2026-12-16 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1387 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-run-answers-what-it-can-decide`.
