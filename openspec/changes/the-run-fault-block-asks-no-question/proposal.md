<!-- reconstructed: 2026-12-18 from issue #961, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A fault of the run's own child escalates the item with an invented retry/abandon question

## Why

- **Observed** ✗: the run escalates every block, including the ones the arm itself describes as the run's own child rather than the item. Those hold no question, so the arm fabricates the only two-way choice a block leaves — `retry the item, or abandon it` — and a decision slot, a queue entry and the owner's attention are spent on a fork the item never posed.
- **Evidence** ⊨: `tools/loop/run.sh` blocked arm — the comment above the fallback admits "most often because the cause is the run's own child rather than the item (a claim with no commit, a timeout, a child that could not start)" and the code then states the sentence. Measured on #894 (2026-11-17): run 1 escalated on its own child at 14:06:44Z; run 2 continued the item and its child wrote the rea
- **Consequence** ⊨: the decision queue holds entries nobody can answer, and the cap that stops a run counts them. The item's own history is the second cost: the attempt that failed said nothing about the item, but the escalation reads as if it did.
- **Shape** ✓: the work is a plan, not a proven one-line fix — `openspec/changes/the-run-fault-block-asks-no-question`, whose three decisions are recorded on this item (the label, the classes that stay blocks, and the retry bound).
<!-- fingerprint: 26edb44a9c6b59d4bb20a8c16e770d8418f2387d1e10adc43a51bd2c2ee6adb1 -->
<!-- tier: b -->
<!-- change: the-run-fault-block-asks-no-question -->

<!-- prio: band=p3 score=4 sev=2 reach=1 conf=2 occ=1 basis=aa38b9aaed862d87ec34a9111b89e04ec79e1b89b9309ab56a761f98e51023ff at=2026-12-17 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 961 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-run-fault-block-asks-no-question`.
