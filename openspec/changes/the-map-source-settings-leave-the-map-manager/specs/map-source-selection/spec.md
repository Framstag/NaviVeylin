# Spec Delta

## MODIFIED Requirements

### Requirement: An unencrypted repository source is marked as such

When the repository source's base URL uses the `http` scheme, the map source editor SHALL mark that source
as unencrypted, at the source together with the URL it applies to. The mark SHALL be informational
only: it SHALL NOT replace the test outcome, SHALL NOT gate the source test, and SHALL NOT ask the
user to confirm anything.

#### Scenario: An http base URL is marked unencrypted

- **WHEN** the repository source's base URL scheme is `http`
- **THEN** the map source editor shows a notice saying the source is unencrypted
- **AND** the notice names the URL it applies to
- **AND** testing that source remains available without further interaction
- **Case**: `MapSourceEditorTest#anHttpBaseUrlIsMarkedUnencrypted`

#### Scenario: An https base URL carries no notice

- **WHEN** the repository source's base URL scheme is `https`
- **THEN** no unencrypted notice is shown for it
- **Case**: `MapSourceEditorTest#anHttpsBaseUrlCarriesNoNotice`

#### Scenario: Marking does not replace the test outcome

- **WHEN** the user runs the source test on an `http` base URL
- **THEN** the test's own result is still reported
- **AND** the unencrypted notice is shown independently of the result
- **Case**: `MapSourceEditorTest#theUnencryptedNoticeDoesNotReplaceTheTestOutcome`

### Requirement: The repository URL field is presented as URL input with its format shown

The field for the repository base URL in the map source editor SHALL show the format it expects (scheme,
host, optional port) and SHALL be presented as URL input, so the platform's text input does not apply prose
conventions — a space inserted after a period, or an auto-capitalised first letter.

#### Scenario: The expected format is shown with the field

- **WHEN** the map source editor shows the repository URL field
- **THEN** an example of the accepted format is visible beside it
- **Case**: `MapSourceEditorTest#theUrlFieldShowsItsFormat`

#### Scenario: URL text is not subject to prose conventions

- **WHEN** the repository URL field is focused and text is entered
- **THEN** the field declares URL input, so no space is inserted after a period and no letter is auto-capitalised
- **Case**: `MapSourceEditorTest#theUrlFieldDeclaresUrlInput`
