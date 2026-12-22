# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: The bounds, the spend and the budget are read by the one typed core

The bound that applies to a role, the spend of an item's children and the run's budget decision SHALL each be read through the one typed core, and no script SHALL re-derive a value the core answers. A rotated event stream SHALL be read as the lower bound it is, and the answer SHALL say so.

#### Scenario: The bound resolution is one answer

- **WHEN** a role and an item class are asked for their bound
- **THEN** the core answers the key that applies, its value and whether it fired, walking the role, the role-with-class and the default key shapes in that order
- **Case**: `core#theBoundResolutionIsOneAnswer`

#### Scenario: The spend is folded once

- **WHEN** an item's event stream is folded
- **THEN** one answer carries turns, tokens, the context worst case, tool calls, the per-role and per-phase split and the share after the item's first gate, and the report's lines are byte-identical
- **Case**: `core#theSpendIsFoldedOnce`

#### Scenario: A rotated stream is a lower bound

- **WHEN** the stream was rotated during the item
- **THEN** the spend answer names the rotation and the report's line carries that note rather than a silently smaller maximum
- **Case**: `core#aRotatedStreamIsALowerBound`

#### Scenario: The budget decision is one object

- **WHEN** the run asks whether it may work another item
- **THEN** the core answers the decision, the reason and the item, with the resume instant when the reason is a wait
- **Case**: `core#theBudgetDecisionIsOneObject`

### Requirement: The engine's command line and exit codes are unchanged by these verbs

Every script SHALL keep the command line it accepts, the exit codes it returns (including the hold's 6) and the human text it prints. A case SHALL be able to select and drive the engine as it did before, and the core SHALL be invoked once per phase, not once per value.

#### Scenario: The exit codes are the same

- **WHEN** the same run is driven with the three verbs behind the scripts
- **THEN** every script exits the value it exited before, and the hold still exits 6 with `resume-at` in its text
- **Case**: `core#theExitCodesAreUnchangedByTheseVerbs`

#### Scenario: One call per phase

- **WHEN** a run drives one item through its phases
- **THEN** the core is invoked once per phase and the count is visible in the run's record
- **Case**: `core#oneCallPerPhase`

#### Scenario: No case needs a new boundary

- **WHEN** the suite runs after the moves
- **THEN** no case's body changed for the core, and each still drives scripts by command line
- **Case**: `core#noCaseNeedsANewBoundary`

### Requirement: The protocol's vocabulary is spelled in the core and nowhere else

The protocol's own words — a result, a mechanism, a bound name, a resume instant, a verdict — SHALL be spelled in the core. A script that spells one SHALL fail the suite, and the two forms a printed line renders SHALL be named by the case with the reason they are the core's rendering rather than a second spelling.

#### Scenario: Every protocol word lives in the core

- **WHEN** the suite reads the engine for the protocol's words
- **THEN** each spelling is in the core and a script that spells one fails the case
- **Case**: `core#theVocabularyIsSpelledOnce`

#### Scenario: The rendered forms are named, not re-spelled

- **WHEN** a script renders a value the core answered
- **THEN** the case lists the two rendered forms it allows and treats any other spelling as a new one
- **Case**: `core#theRenderedFormsAreNamed`
