## ADDED Requirements

### Requirement: A scanned file carries no conflict marker

Every file the hygiene pass scans SHALL be held against the three Git conflict-marker shapes — a line beginning
`<<<<<<< `, a line of exactly seven `=`, and a line beginning `>>>>>>> `. The pass SHALL refuse a marker and SHALL
name the file and the line, because a marker line is not the artifact's content and every other check reads a
property it does not have.

#### Scenario: A conflict marker is refused with its file and line

- **WHEN** a scanned file carries a line beginning `<<<<<<< `, a line of exactly seven `=`, or a line beginning `>>>>>>> `
- **THEN** the pass fails and names the file and the line of each marker
- **Case**: `artifact-hygiene#aConflictMarkerIsRefused`
