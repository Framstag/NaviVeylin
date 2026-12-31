# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: A protocol verb lands in one change that keeps the boundary

A change that moves a protocol computation into the typed core SHALL replace exactly one script's computation with an existing core verb, keep that script's command line, exit codes and human output unchanged, and land green on its own without depending on a later change.

#### Scenario: One verb replaces one script's computation

- **WHEN** a slice moves a computation to a core verb
- **THEN** the script's cases pass with their command lines, exit codes and output unchanged
- **Case**: `report#spendComesFromTheCoreVerb`

#### Scenario: The replaced computation leaves no jq

- **WHEN** a slice names the computation it moves
- **THEN** the script carries no `jq` expression for that computation afterwards
- **Case**: `core#aReplacedScriptHasNoJqForIt`

#### Scenario: A slice names no successor dependency

- **WHEN** a slice cannot land green without another change
- **THEN** it is split further rather than sequenced, and the plan names no dependency
- **Case**: `core#aCoreSliceNamesNoSuccessorDependency`
