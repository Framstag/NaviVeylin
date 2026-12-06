## ADDED Requirements

### Requirement: A shipped spec's requirement bound is read

Every requirement body of every shipped capability spec under `openspec/specs/`, nested capabilities included,
SHALL be held against the 500-character bound by the hygiene pass, and the number of bodies over it SHALL be
counted against a recorded baseline the tree only ever counts down from. The pass SHALL refuse a count above
that baseline and SHALL print the count beside the baseline on every run, pass or fail.

#### Scenario: An over-long requirement above the baseline is refused, one at the bound is not

- **WHEN** a capability spec carries a 501-character requirement and another carries one of exactly 500, and the
  tree already holds its baseline number of over-long requirements
- **THEN** the pass fails naming the 501-character requirement's file and its index among that file's
  requirements, does not count the 500-character one, and prints the number of over-long requirements beside the
  baseline it is read against
- **AND** the case `artifact-hygiene#theShippedSpecRequirementBoundIsRead` exercises this: a fixture whose
  requirement body is 501 characters is refused at `spec.md:0 (501 characters)`, one of exactly 500 characters
  passes with `0 (baseline 0)` printed, and a tree recording a baseline of one accepts one over-long body and
  prints `1 (baseline 1)`
