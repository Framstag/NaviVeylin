## ADDED Requirements

### Requirement: An explicit profile override layers over the project profile

When `--profile <path>` names a profile document, the tooling SHALL resolve it as a top-level override of the
working tree's `tools/tooling.json`: a key absent from the override SHALL keep the default's value, and a key
present SHALL replace the default's value whole. The resolved layered profile SHALL be what preflight, policy
checks and closure state reads see.

#### Scenario: A profile naming only the base branch keeps the default allowlist and closure state

- **WHEN** `close.sh` runs with `--profile` naming a document that carries only `baseBranch`
- **THEN** the default profile's `allowedAuthors` and `roles` still apply, so the login the default permits
  closes the item and the default closure state is recorded
- **Case**: `close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist`

#### Scenario: A profile that names allowedAuthors replaces the allowlist

- **WHEN** `close.sh` runs with `--profile` naming a document whose `allowedAuthors` omits the login
- **THEN** the preflight refuses with `author-not-allowlisted` and nothing is written to the tracker
- **Case**: `close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist`

LOOP-ROUTE: guidelines/BacklogTooling.md §10
