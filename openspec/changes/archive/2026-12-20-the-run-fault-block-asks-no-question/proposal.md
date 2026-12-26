# A fault of the run's own child escalates the item with an invented retry/abandon question

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

- **Root cause:** every block class ends the same `blocked` outcome in `tools/loop/run.sh`, whose blocked arm escalates
  every block and, when neither the reviewer nor the worker wrote a decision, invents the two-way sentence "retry the
  item, or abandon it" — including for the three classes that name a fault of the run's own child (`child-failed`,
  `uncommitted`, `unverified`), so a decision label, a comment and a queue entry are spent on a fork the item never
  posed.
- **Verified in the tree:** `tools/loop/evidence.sh`'s `block()` sets `outcome="blocked"` for every class; the blocked
  arm of `tools/loop/run.sh` still states the invented sentence at its fallback; `tools/loop/state-item.sh`'s
  `cmd_done` accepts `cut` only beside `bound`.
- **Red test:** cases `run#aRunFaultBlockAsksNoQuestion`, `run#childClaimWithoutCommitIsACut`,
  `run#claimedGateWithoutEvidenceIsACut` and `state#aCutNamesTheRunFaultThatEndedIt` fail on the base commit
  `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` — the run cases assert `cut` and the base answers `blocked`, and the state
  case asserts a run-fault class beside a `cut` and the base refuses the record. Logs are in `evidence/`.
- **Surface:** 2 cases added, 2 rewritten, 0 fixtures realigned — `tools/look.sh 'retry the item, or abandon it'` printed
  27 matches in 20 files (archives included); `tools/look.sh 'stop-reason belongs to a blocked item'` printed 1 match in
  1 file.
- **Owning capability:** `agent-issue-loop`.
- **Owning guideline:** `guidelines/Backlog.recipes.md` (Refusals, records and the landing).

## What changes

- `tools/loop/run.sh` maps a block whose class is `child-failed`, `uncommitted` or `unverified` to `cut` before the
  terminal arms, so no decision label, comment or queue entry is written and the next run starts the item again.
- `tools/loop/state-item.sh` accepts those three classes beside a `cut`, keeps recording `stopReason`, and refuses a
  cut that carries one of the classes naming a finding about the item (`outside-write`, `refused`, `unmergeable`,
  `child-blocked`).
- The run cases and the state case that asserted the old block behaviour are rewritten, and the new case
  `run#aRunFaultBlockAsksNoQuestion` covers the child-failed arm; mutations 29.4 and 29.5 guard the two production
  edits.
- `guidelines/Backlog.recipes.md` states the rule and `tools/loop/layout.tsv` records the two raised file bounds.
