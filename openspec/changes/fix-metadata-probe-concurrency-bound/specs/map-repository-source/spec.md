## ADDED Requirements

### Requirement: Repository metadata probes use one shared concurrency bound

The app SHALL fetch repository database metadata through one shared limiter, with no more than four metadata
probes in flight across repository update comparisons and repository-tree leaf probes.

#### Scenario: Installed-region comparisons share the metadata probe bound

- **WHEN** the app compares five or more installed repository maps with their published version slots
- **THEN** at most four metadata probes are in flight at once
- **AND** the comparison still returns one item per compared installation in installation order
- **Case**: `MapUpdateCheckerTest.concurrentInstalledRegionComparesStayWithinTheBound`

#### Scenario: Leaf expansion shares the metadata probe bound

- **WHEN** the user expands a repository directory containing five or more leaves
- **THEN** at most four leaf metadata probes are in flight at once
- **AND** each leaf still reaches its loaded metadata state
- **Case**: `MapManagerRepositoryTreeTest.concurrentLeafProbesStayWithinTheBound`
