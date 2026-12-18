## ADDED Requirements

### Requirement: The mutation pass works its red records one at a time, so a 486-record pass costs hours: one engine copy per worker make

The mutation pass works its red records one at a time, so a 486-record pass costs hours: one engine copy per worker makes it ~40 min


#### Scenario: oneBranchPerItemOffTheBase

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `worktree#oneBranchPerItemOffTheBase`

#### Scenario: refusesWhenMainAdvanced

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `worktree#refusesWhenMainAdvanced`

