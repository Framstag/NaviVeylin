## ADDED Requirements

### Requirement: The maintainability budget is measured per function

The architecture suite SHALL carry the `kotlin:S3776` budget the item's analysis reports, as one case that measures
each reported function of each reported file against the allowance the analysis names for it, and SHALL fail naming
the file, the function, the measured value and the allowance while any of them is over it. The case SHALL count at an
upper bound of the analyzer's own number — each `if` (an `else if` costs one and opens no nesting), `for`, `while`,
`catch` and `when` one plus one per enclosing brace block, each `when` entry and each bare `else` one, and each `&&`
and each `||` one — because brace depth is never smaller than the analyzer's nesting level and the analyzer counts a
sequence of logical operators once: a function under this budget is under the rule's allowance. The allowances and the
reported numbers SHALL name the analysis they were taken from, its timestamp and the revision, so a re-measurement is a
new reading of the same case and not a re-pricing of the budget to fit the tree.

#### Scenario: A function over its allowance fails the case

- **WHEN** a function the analysis reports at or above the allowance measures over that allowance in the tree
- **THEN** the case fails, naming the file, the function, the measured value, the allowance and the analysis the
  allowance came from, and it passes only once every named function is at or under its allowance
- **Case**: `SonarComplexityTest#theSevenReportedFunctionsAreUnderTheirAllowance`
