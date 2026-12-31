# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: The gate, a local run and the CI legs select by one derived mechanism

For the same delta, the case set a gate, a local run and a CI leg select SHALL be derived by one mechanism from the same declared case debt. A local or gate selection SHALL NOT omit a case a CI leg would select for that delta, except where the caller explicitly asks for a tier or shard.

#### Scenario: The gate and the CI leg resolve the same delta to the same set

- **WHEN** the gate and a CI leg are given the same delta
- **THEN** the resolved case sets agree and any difference is named as a failure
- **Case**: `driver#theGateAndTheCiLegSelectTheSameSet`

#### Scenario: The fast tier names the slow cases it skipped

- **WHEN** the gate runs the fast tier over a selection holding slow cases
- **THEN** its summary names the slow cases it did not run
- **Case**: `driver#theFastTierNamesTheSlowCasesItSkipped`

#### Scenario: A shard leg names its share

- **WHEN** a CI leg runs a shard of the one selection
- **THEN** its summary names the shard and the cases it covered
- **Case**: `driver#aShardLegNamesItsShare`

#### Scenario: An empty delta is stated, not silent

- **WHEN** a caller allows an empty intersection with the debt
- **THEN** the run prints the line naming the file set and exits 0
- **Case**: `driver#anEmptyDeltaIsStatedWhenTheCallerAllowsIt`
