## ADDED Requirements

### Requirement: The leftover patch leaves out the change the item was handed

When the run copied a prepared change directory into the item's worktree, the `keep_leftovers` patch SHALL name that
change directory in its header, SHALL state how many paths under it the patch left out, and SHALL NOT copy any path
under it into the patch.

#### Scenario: The leftover patch leaves out the change the item was handed

- **WHEN** the wall-clock cap ends an item's worker in a worktree where the run copied in the item's prepared change
- **THEN** `<item dir>/leftover-from-killed-run.patch` carries the worker's own files and none of that change
  directory's paths, and its header names the change directory and how many paths it left out
- **Case**: `run#thePatchCarriesOnlyWhatTheItemWrote`
