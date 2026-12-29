# Spec Delta — map-source-selection

## MODIFIED Requirements

### Requirement: An unencrypted repository source is marked as such

When the repository source's base URL uses the `http` scheme, the map manager SHALL mark that source
as unencrypted, at the source together with the URL it applies to. The mark SHALL be informational
only: it SHALL NOT replace the test outcome, SHALL NOT gate the source test, and SHALL NOT ask the
user to confirm anything.

#### Scenario: An http base URL is marked unencrypted

- **WHEN** the repository source's base URL scheme is `http`
- **THEN** the map manager shows a notice saying the source is unencrypted
- **AND** the notice names the URL it applies to
- **AND** testing that source remains available without further interaction

#### Scenario: An https base URL carries no notice

- **WHEN** the repository source's base URL scheme is `https`
- **THEN** no unencrypted notice is shown for it

#### Scenario: Marking does not replace the test outcome

- **WHEN** the user runs the source test on an `http` base URL
- **THEN** the test's own result is still reported
- **AND** the unencrypted notice is shown independently of the result

## ADDED Requirements

### Requirement: Selecting a cleartext repository source respects the active build's transport policy

Before accepting an unencrypted repository source as the active source, the app SHALL ask the active
build's transport policy whether cleartext traffic to the URL's host is permitted. When the policy
refuses cleartext, the source SHALL NOT become active, the selection SHALL NOT be persisted, no
switch plan or confirmation SHALL open, the installed maps and basemap SHALL stay untouched, and
the refusal SHALL be reported to the user naming the URL. When the policy permits cleartext, the
switch SHALL proceed as for any other source.

#### Scenario: A cleartext source a refusing build cannot activate

- **WHEN** the user selects a repository source whose base URL is `http://` and the active build's
  policy refuses cleartext to its host
- **THEN** the repository source is not the active source
- **AND** the selection is not persisted
- **AND** no pending switch opens and no installed map is deleted
- **AND** the user sees an error naming the normalised URL that the build refuses cleartext

#### Scenario: A cleartext source a permitting build activates

- **WHEN** the user selects a repository source whose base URL is `http://` and the active build's
  policy permits cleartext to its host
- **THEN** the repository source becomes the active source
- **AND** the selection is persisted
