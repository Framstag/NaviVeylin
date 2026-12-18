<!-- reconstructed: 2026-12-18 from issue #1432, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The priority band the metadata pass computes steers no selection: the queue's rank reads class and category and never prio/

## Why

- **Observed** ✗: the metadata pass computes a band for every item — `prio/p0` … `prio/p3`, from severity × reach + confidence, written as a label and as a `<!-- prio: band=… -->` marker — and **the loop reads none of it**. An item's band changes nothing about when it is worked.

- **Evidence** ⊨: `grep -rn 'prio/' tools/loop/` answers nothing on 2026-12-17, while the pre-screen's rank (`tools/loop/prescreen.sh:832-866`) reads `class`, `category`, `pinned` and `issue`. That day the queue was led by `build-and-harness` and `verification` whatever the bands said, and a `prio/p1` product bug stood behind `prio/p3` harness items. The bands themselves are written by `tools/issu

- **Mechanism** ⊨: the ranking expression sorts on `class_rank` and `cat_rank` and the issue number; there is no band key. The one override that exists — `agent/next-up` (`prescreen.sh:861`) — lifts a single item a person labelled by hand, and since `pin-plan.sh` became pinless nothing writes it.

- **Why it matters** ⊨: the metadata pass is the project's own answer to "what matters most", and the loop is the thing that acts on it. Leaving the band out means the most expensive computation the backlog makes is decoration, and the operator pays it by reading the queue and pinning by hand.

- **The change**: `openspec/changes/the-queue-leads-with-the-priority-band/` — the band as the rank's first key, the ladder and class order inside it, the order read from the profile's `bands.edges`, an unscored item last with `band: null` recorded, and the pin still above everything. Four scenarios with their cases.

- **What it does not touch** ⊨: the exclusion verdicts, the decision cap, the in-flight ceiling, the worked-class deprioritisation and the re-screening. This changes the order of the workable items, not which items are workable.
<!-- fingerprint: 4b9c17c90571f24ca634dddb0eb266ddcf814d18b4756b327eaff334d3c33676 -->
<!-- tier: b -->
<!-- change: the-queue-leads-with-the-priority-band -->

<!-- prio: band=p3 score=6 sev=4 reach=1 conf=2 occ=1 basis=3c3e8232b360fe423821b2898c981078faed5d34bf3cff1cca4dcdd8f56c50be at=2026-12-18 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1432 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-queue-leads-with-the-priority-band`.
