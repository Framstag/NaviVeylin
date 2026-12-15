## ADDED Requirements

### Requirement: The maintainability budget is measured per function

The architecture suite SHALL carry the `kotlin:S3776` budget the analysis reports as one case that measures
each reported function of each reported file against the allowance the analysis names, and SHALL fail naming the
file, the function, the measured value and the allowance while any is over it. The case counts the tree's own
budget, not the analyzer's number: a function under its allowance is not proven clear of the rule. The allowances
SHALL name the analysis, its timestamp and revision.

#### Scenario: A function over its allowance fails the case

- **WHEN** a named function measures over its allowance in the tree
- **THEN** the case fails, naming the file, the function, the measured value and the allowance, and it passes only
  once every named function is at or under its allowance
- **Case**: `SonarComplexityTest#theSevenReportedFunctionsAreUnderTheirAllowance`
