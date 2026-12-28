## ADDED Requirements

### Requirement: An emptied live change is refused by the pre-screen

A pre-screen pass SHALL walk the project's configured change family before selecting an item: a live change
directory (any directory under the family other than `archive`) that carries its `.openspec.yaml` and no
other file SHALL be reported as `change-empty=<family>/<name>`, and the arm SHALL return `LOOP_REFUSE` (exit
5) so the run records the pre-screen's exit status and starts no agent. A live change directory that still
holds any other file SHALL pass the walk unchanged.

#### Scenario: A change emptied under the run is named

- **WHEN** a run's pre-screen pass runs on a tree whose live change family holds a directory carrying its
  `.openspec.yaml` and no other file
- **THEN** the pre-screen arm prints `change-empty=<family>/<name>` for that directory and exits 5, the run
  records a stop reason naming the pre-screen's exit 5, and no agent process is started, while a live change
  directory holding another file is not refused and names no `change-empty=` line
- **Case**: `run#aChangeEmptiedUnderTheRunIsNamed`
