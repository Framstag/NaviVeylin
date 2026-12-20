## ADDED Requirements

### Requirement: A tracked path no glob names is refused

The gate SHALL walk its profile's globs against the whole tracked tree and SHALL refuse by name every tracked path no
step's glob names and no reasoned row of `tools/gate-coverage-allow.txt` names. An absent allowlist, a row naming no
path and a row with no reason SHALL each be refused. A glob of `*` SHALL NOT count as naming a path.

#### Scenario: A tracked path no glob names is refused by name

- **WHEN** a project's profile names globs that leave one of its tracked paths unmatched, and no allowlist row names
  that path
- **THEN** `tools/check-gate-coverage.sh` prints that path as `LOOP-GATE-COVERAGE-UNNAMED: <path>`, prints `unnamed=1`
  and exits 1
- **Case**: `gate#aPathNoGlobNamesIsRedNotGreen`

#### Scenario: A path the allowlist names with its reason passes

- **WHEN** the allowlist carries a row for that path with a reason
- **THEN** the tool names no path, prints `allowlisted=1` and `unnamed=0`, and exits 0
- **Case**: `gate#aPathNoGlobNamesIsRedNotGreen`

#### Scenario: A row that explains nothing or names no path is refused

- **WHEN** the allowlist carries a row with no reason or no path, or the allowlist the profile names is not there
- **THEN** `tools/check-gate-coverage.sh` prints a `LOOP-GATE-COVERAGE-REFUSED` line naming the row or the absent file
  and exits 2
- **Case**: `gate#aPathNoGlobNamesIsRedNotGreen`

#### Scenario: Every delta owes the coverage step

- **WHEN** a delta touches any tracked path, whatever the profile's globs name
- **THEN** the gate's plan for it owes `bash tools/check-gate-coverage.sh`, and the plan is not the empty green
  `nothing owed` verdict
- **Case**: `gate#aPathNoGlobNamesIsRedNotGreen`
