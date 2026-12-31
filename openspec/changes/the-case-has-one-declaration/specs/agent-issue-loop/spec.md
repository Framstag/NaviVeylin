# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: A case is declared once, by its own definition

A shell case SHALL be declared by the function that holds its body. Its name in the declared set and its arm in the dispatcher SHALL be derived from that definition, so adding a case SHALL NOT require editing a second list or an arm table.

#### Scenario: A case definition declares the case

- **WHEN** a case function is added to a group's cases file
- **THEN** `--list` names the case and the suite runs it without any index edit
- **Case**: `driver#aCaseFunctionDeclaresItself`

#### Scenario: A declared case without a body is refused

- **WHEN** the suite finds a declared name with no case body
- **THEN** it fails naming the name and the missing body
- **Case**: `driver#noCaseIsDeclaredWithoutABody`

#### Scenario: A body without a declaration is refused

- **WHEN** a case body exists and the derived set does not list it
- **THEN** the suite fails naming the function
- **Case**: `driver#everyCaseBodyIsDeclaredByItsDefinition`

#### Scenario: Chunks are cut from the ordered definitions

- **WHEN** a group's cases exceed the 1 200-line chunk bound
- **THEN** the chunker re-cuts the chunks and no hand row list is edited
- **Case**: `driver#aGroupIsCutByItsOwnTool`

### Requirement: A case's file debt follows the phases its run reached

A case's owed files SHALL be derived from the phases its run reached through the phase-owner declaration, or from the coarse helper/body set where no trace row exists. A hand-written `# files:` declaration SHALL NOT be required.

#### Scenario: A traced case owes its phase owners

- **WHEN** a case's run reached the `gate` phase
- **THEN** the `--files` selection for `tools/loop/gate-arm.sh` selects that case with no `# files:` comment
- **Case**: `driver#aCasesFileDebtFollowsItsRun`

#### Scenario: A case with no trace keeps the coarse set

- **WHEN** a case has no trace row
- **THEN** selection still resolves its helpers and body paths and no failure is raised
- **Case**: `driver#aCaseWithoutATraceKeepsTheCoarseSet`
