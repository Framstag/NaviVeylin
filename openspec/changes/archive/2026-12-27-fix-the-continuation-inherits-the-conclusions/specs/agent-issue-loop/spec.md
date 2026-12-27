## ADDED Requirements

### Requirement: A continuation inherits what its predecessor concluded

The run SHALL hand a continuation what the process before it concluded, not only what it read. The two worker
prompts SHALL require a three-part block — **established** with the pointer that proves each part, **rejected and
why**, and **left** — kept as the child works at the item's own directory, so a bound that ends it between turns
still leaves it. `continuation_prep` SHALL name that path to the continuation, and record `LOOP-CONCLUSIONS: absent`
when the block is not there.

#### Scenario: A continuation is handed what its predecessor concluded

- **WHEN** the run ends an item's first worker at the checkpoint and starts its continuation, and that worker kept the
  three-part block at the item's own directory
- **THEN** the rendered continuation prompt names the block's path, beside the ledger of what the first process read
  and the path of its report
- **Case**: `run#theContinuationIsHandedWhatItsFirstWorkerConcluded`

#### Scenario: A worker that left no conclusions is reported, not inherited empty

- **WHEN** the run ends a first worker that kept no block and starts its continuation
- **THEN** the run records `LOOP-CONCLUSIONS: absent` and the continuation's prompt says the block is absent, so the
  successor knows it starts from what the tree holds
- **Case**: `run#aWorkerThatLeftNoConclusionsIsReported`
