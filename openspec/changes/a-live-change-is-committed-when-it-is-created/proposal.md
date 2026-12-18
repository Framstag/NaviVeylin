<!-- reconstructed: 2026-12-18 from issue #1393, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A live change lives only in one machine's ignored directory, so a local loss takes an item's plan

## Why

Reshaped **too-wide** into a split by the owner (2026-12-18, `shaping-inbox`); this container now holds the children below.

- **Why split** ⊨: the 2026-12-18 continuation was handed a leftover patch the prompt listed as 208 files / 204 hunks (212 files, 217 hunks, 1 046 669 B on disk, **16** `openspec/changes/` directories) and ended at the recorded context bound of 200000 tokens at 201245 (`.pi/issue-loop/items/1393/worker-prompt-continuation.md`). The plan `openspec/changes/a-live-change-is-committed-when-it-is-creat

- **Children** (all `Task`, parent #1393, tier A, filed 2026-12-18):
  - #1455 — the ignore rule goes, the item's first commit carries the change, `x-issue` is written at creation, and the run deletes the source copy after the first commit (row 1)
  - #1452 — `end-item` refuses to land a branch that does not carry the change the item names (row 2)
  - #1453 — the copy-in and restore arms refuse to replace a base-carried change (naming both paths), and the pre-screen refuses a change declaring `x-issue: none` (rows 3 and 6 combined by the owner)
  - #1454 — the run's leftover patch and dirty-tree guards stop taking every untracked live change (row 4)

- **Row 5 rule decided (2026-12-18)** ⊨: **option 3+2** — clean the dead live changes, then commit the remaining live changes on main in one commit. Measured today: 37 live dirs = 11 naming CLOSED items (7 already carry an archived twin — duplicate consumed sources; 4 closed without an archive: #95, #1134, #1349, #1173), 2 with no `x-issue:` (`settings-taxonomy-and-surface` from 2026-11-14; `the-c

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1393 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-live-change-is-committed-when-it-is-created`.
