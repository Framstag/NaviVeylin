# Spec Delta

## MODIFIED Requirements

### Requirement: A green run reports what it verified

A passing run SHALL report the number of declaration rows read, the number of source files classified,
the number of exemptions still outstanding and the number of rules evaluated, so that a run which
verified nothing cannot pass silently. The classified file count SHALL be read from the source set the
check classifies, never written into the case as a literal of the tree's current size.

#### Scenario: The figures are reported

- **WHEN** the check passes
- **THEN** its output states the declaration row count, the classified file count, the outstanding
  exemption count and the rule count, with the classified count equal to the number of source files
  the check's source set holds rather than to a number the case carries
- **Case**: `StructureReportTest#greenRunPrintsFigures`

#### Scenario: The classified count is derived, not pinned

- **WHEN** the case that checks the green run's figures is read
- **THEN** it compares the classified file count against the source set the check classifies and carries
  no numeric literal of the tree's size against that count and none in the summary it expects
- **Case**: `StructureReportTest#theClassifiedFileCountIsNotPinnedToTheTree`

#### Scenario: An empty declaration cannot pass

- **WHEN** the declaration holds no rows while source files exist
- **THEN** the check fails rather than reporting zero violations
- **Case**: `StructureDeclarationTest#emptyDeclarationFails`
