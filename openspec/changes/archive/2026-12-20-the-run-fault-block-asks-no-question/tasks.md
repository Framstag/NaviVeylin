# Tasks — A fault of the run's own child escalates the item with an invented retry/abandon question

## 1. The work

- [x] 1.1 The cases assert the run-fault classes end a `cut` and record their class; run them on the base and keep the
  red logs in `evidence/`.
- [x] 1.2 `tools/loop/run.sh` maps `child-failed`, `uncommitted` and `unverified` to `outcome="cut"` before the
  terminal arms; verify with `run#aRunFaultBlockAsksNoQuestion`, `run#childClaimWithoutCommitIsACut` and
  `run#claimedGateWithoutEvidenceIsACut`.
- [x] 1.3 `tools/loop/state-item.sh` accepts those three classes beside a `cut` and refuses an item-finding class
  beside one before writing; verify with `state#aCutNamesTheRunFaultThatEndedIt`.
- [x] 1.4 `guidelines/Backlog.recipes.md` states the rule and points at the renamed case.
- [x] 1.5 `tools/loop/layout.tsv` bounds match the two grown files and `tools/loop/tests/loop-mutations.sh` records
  the renamed case, mutation 892.1's bound and mutations 29.4/29.5; verify with `driver#noEngineFileExceedsItsBound`.

## 2. The cases

- [x] 2.1 `state#aCutNamesTheRunFaultThatEndedIt`
- [x] 2.2 Revert-check: mutations 29.4 and 29.5 each go red on the named case and green after restore.

## 3. Documents and evidence

- [x] 3.1 The guideline that owns the rule states it (`guidelines/Backlog.recipes.md`, Refusals, records and the
  landing).
- [x] 3.2 `openspec validate the-run-fault-block-asks-no-question --strict` passes.
