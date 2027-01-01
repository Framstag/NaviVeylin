# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: A change the item names is handed to its worktree

When an item's body records a change, the run SHALL see that change's directory in the item's worktree before the
worker starts: copied whole from the project's tree, or already carried by the base the worktree was cut from, and
never copied over from the working tree. A change the tree does not hold SHALL refuse the item, never produce an
empty directory.

#### Scenario: The named change is in the worktree the worker gets

- **WHEN** an item's body records `<!-- change: add-x -->` and the project's tree holds `openspec/changes/add-x/`
- **THEN** the item's worktree carries that directory with every file it had, before the worker process starts, and
  the run records the source path and the copy's file count
- **Case**: `worktree#theNamedChangeIsCopiedIntoTheItem`

#### Scenario: A change the base carries starts the item as it stands

- **WHEN** the change the item names is committed on the base the worktree is cut from
- **THEN** `start-item` accepts the item, says the base already carries the change, and the worktree's copy is the
  base's — the working tree's version is never written over it
- **Case**: `worktree#aChangeTheBaseCarriesIsUsedAsItStands`

#### Scenario: A change the base carries is worked, not recorded as landed work

- **WHEN** a run starts an item whose named change the base carries
- **THEN** the item is worked rather than recorded `skipped`/`settled`, which is what the run did while the copy-in
  refused that state
- **Case**: `run#aChangeTheBaseCarriesIsWorkedNotSkipped`

#### Scenario: A change the tree does not hold refuses the item

- **WHEN** an item names a change no directory of that name holds
- **THEN** the item is refused with the path the run looked for, before a branch or a child exists, and no empty
  change directory is created in the worktree
- **Case**: `worktree#aMissingChangeRefusesTheItem`

#### Scenario: A change that is not ready refuses the item

- **WHEN** the profile's readiness check reports any refusal for the named change at the moment the item is selected
- **THEN** the item is left open with the checker's verdict line recorded on it, and no child is started
- **Case**: `prescreen#aChangeThatIsNoLongerReadyIsRefused`
