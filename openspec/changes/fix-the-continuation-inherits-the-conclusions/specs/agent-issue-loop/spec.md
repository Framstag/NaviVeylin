## ADDED Requirements

### Requirement: A continuation inherits what its predecessor concluded

The run SHALL hand a continuation child what the process before it concluded, not only what it read: the two worker
prompts SHALL require a child to keep a three-part block — what it **established** with the pointer that proves each
part, what it **rejected and why**, and what it **left** — as it works, at the item's own directory, so that a bound
which ends the child between turns still leaves it. `continuation_prep` SHALL name that path to the continuation and
SHALL record `LOOP-CONCLUSIONS: absent` when the block is not there, rather than let the successor re-derive what
nobody wrote.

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
