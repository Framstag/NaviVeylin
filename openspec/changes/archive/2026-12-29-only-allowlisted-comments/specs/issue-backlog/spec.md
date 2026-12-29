## ADDED Requirements

### Requirement: Comments are read only from allowlisted authors

Every read of an issue's comments SHALL discard comments whose `author.login` is absent or not on the profile's
`allowedAuthors`. The filtered thread SHALL be the only one the issue tooling, the sensor engine, the loop's
pre-screen, its auto-answer path and the work package read, so a comment by an unlisted author SHALL NOT reach a
queue, a transition or a model prompt.

#### Scenario: An unlisted comment is dropped before the queue reads it

- **WHEN** an item's last comment was written by an author outside the profile's allowlist
- **THEN** the decision and shaping queues, the answer path and the work package read the allowlisted author's
  earlier comment or none, and the unlisted text appears in no queue or package
- **Case**: `decisions#anUnlistedCommentIsIgnored`, `shaping#anUnlistedCommentIsIgnored`,
  `answer#anUnlistedCommentDoesNotChangeTheQuestion`, `prompt#anUnlistedAuthorsCommentNeverReachesThePackage`

#### Scenario: An unlisted comment cannot change a state, a branch answer or a measurement

- **WHEN** an unlisted author posts a branch answer, a parking marker, a duplicate marker or a sensor measurement
  marker
- **THEN** the pre-screen, resolver, duplicate sweep and sensor report ignore it
- **Case**: `prescreen#anUnlistedAnswerDoesNotReworkTheBranch`,
  `resolver#anUnlistedParkingMarkerIsIgnored`, `duplicates#anUnlistedDuplicateMarkerIsIgnored`,
  `report#anUnlistedCommentIsIgnored`
