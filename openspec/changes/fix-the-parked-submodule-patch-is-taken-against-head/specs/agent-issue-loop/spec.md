# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A parked submodule's patch is taken against the module's `HEAD`

The parking step SHALL write each dirty submodule's tracked difference as a patch taken against that submodule's
`HEAD`, so that work the child staged is carried by the patch exactly as work it left unstaged is, and a path the
submodule still reports untracked SHALL keep being copied whole beside the patch.

#### Scenario: A staged new file is carried by the parked patch

- **WHEN** a run starts on a kept worktree whose dirty submodule carries a new file staged in the module's index
- **THEN** the parked patch carries that file as a `new file mode` hunk naming it, and the file the module still
  reports untracked is copied whole beside the patch
- **Case**: `run#aParkedSubmodulePatchCarriesAStagedNewFile`
