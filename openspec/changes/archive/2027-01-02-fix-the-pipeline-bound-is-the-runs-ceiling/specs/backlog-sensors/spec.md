## ADDED Requirements

### Requirement: A row that measures the run's own pipeline is bounded by the ceiling the run declares

A row that measures the run's own change pipeline SHALL take its bound from the ceiling the run declares in its
profile, read by the row's own command, rather than from a second copy of that number in the checks' registry. The
finding the reading emits SHALL name the bound it compared, so the item it files carries the number the run
declares. A ceiling the command cannot read SHALL be reported as the engine's error outcome, naming what it could
not read, and SHALL NOT be read as a pass.

#### Scenario: A reading over the declared ceiling is a condition that names it

- **WHEN** the requests standing open are over the ceiling the run declares
- **THEN** the row reports a violation whose finding carries that ceiling as the bound it compared
- **Case**: `sensors#thePipelineBoundIsTheRunsCeiling`

#### Scenario: A raised ceiling reaches the pipeline's alarm

- **WHEN** the ceiling the run declares is raised above the requests standing open
- **THEN** the row's reading is clear, and its finding carries the raised figure
- **Case**: `sensors#thePipelineBoundIsTheRunsCeiling`

#### Scenario: A ceiling that cannot be read is an error, not a pass

- **WHEN** the ceiling the profile declares is not a number
- **THEN** the reading reports the engine's error outcome naming the ceiling it could not read, and files nothing
- **Case**: `sensors#thePipelineBoundIsTheRunsCeiling`
