## ADDED Requirements

### Requirement: The item phase's arms are the body file's, not the entry's

Every arm of the `item` phase SHALL be a function of the file its `phases.tsv` row names, and the entry SHALL enter it
through one call. An arm that stands inline in `tools/loop/run.sh` is refused, because the table's owner cell then
misdirects and the read a change owes is the whole entry.

#### Scenario: The gate-side arms of the item phase are the child's

- **WHEN** `pre_gate_round` and `corrective_round` are `tools/loop/child.sh`'s functions, the entry calls each once and
  `pre_gate_ready` guards the second
- **THEN** `run#thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies` passes, `layout.tsv`'s `child.sh` row owns
  both names, `shared.tsv` declares each as `child.sh`'s read by `run.sh`, and no `phases.tsv` row names the entry

#### Scenario: An inline arm is refused

- **WHEN** the entry's call to the first arm is replaced by `:`, or the second arm's name is changed in `child.sh` and
  not in its row
- **THEN** that case fails under mutation `1229.1` or `1230.1` respectively, and the tree is restored green
