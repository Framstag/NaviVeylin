## ADDED Requirements

### Requirement: A repository is fetched over an authenticated transport

The shipped build SHALL refuse cleartext transport app-wide, SHALL validate a repository source's scheme as `https`
before a download starts, and SHALL keep any development exception in the debug source set alone.

#### Scenario: A cleartext source is refused

- **WHEN** a repository source names an `http` URL
- **THEN** the source refuses it as a cleartext source, before any request is made
- **AND** an `https` URL is the only scheme it accepts, a value that is neither is reported as unusable
- **Case**: `RepositoryUrlPlannerTest#aCleartextSourceIsRefused`

#### Scenario: The shipped build permits no cleartext

- **WHEN** the shipped network security config and the main manifest are read
- **THEN** the config states `cleartextTrafficPermitted="false"` on its `<base-config>` and no element in it permits cleartext
- **AND** the main manifest references that config
- **Case**: `CleartextTransportPolicyScannerTest#theShippedConfigDeniesCleartext`
