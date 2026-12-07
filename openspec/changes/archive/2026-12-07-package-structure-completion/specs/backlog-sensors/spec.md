## ADDED Requirements

### Requirement: A measurement may address one declared package

A registry row SHALL permit its subject to be one declaration row's package, reporting that package's extent or
its cohesion as the condition, and SHALL carry the package's `(module, package)` as the fingerprint, so the
issue names the package and closes when that package's measurement clears. A row below the file floor its
metric requires SHALL report nothing rather than a healthy verdict.

#### Scenario: The extent of one package

- **WHEN** a declared row's package holds more files than the row's bound for the required consecutive runs
- **THEN** one issue names that `(module, package)` with the measured count, and it closes when the row measures
  at or below the bound
- **Case**: `packageExtent#aPackageOverItsBoundIsOneIssue`

#### Scenario: The cohesion of one package

- **WHEN** a package's largest connected component holds more than the blob floor's share of its files
- **THEN** the issue carries that share as the measurement and the `(module, package)` as the fingerprint
- **Case**: `packageCohesion#theLargestComponentShareIsTheMeasurement`

#### Scenario: A package too small to have a share

- **WHEN** a package holds fewer files than the cohesion metric's floor
- **THEN** the metric reports no condition for it, so a three-file package cannot be a false blob
- **Case**: `packageCohesion#aRowBelowTheFileFloorReportsNothing`