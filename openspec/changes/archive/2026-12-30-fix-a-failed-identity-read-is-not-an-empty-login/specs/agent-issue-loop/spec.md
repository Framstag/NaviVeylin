# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: An identity that could not be read is not a refusal

An identity that could not be read SHALL NOT be reported as `author-not-allowlisted`: a tracker that did not
answer SHALL answer `tracker-unreachable` with no verdict, and only an answer that names no identity may be
reported as a policy refusal. A read that **failed** — the transport's failure, or the tracker's own answer that
the retry seam passes straight through — is not an answer that names no identity: it SHALL carry the status of its
own, so that no failure of the identity read is read as an empty successful login. The identity SHALL be read
once, in the shared preflight every write path calls, so no call site can fold the distinction back into an empty
string; a decision that needs no identity — `check`, which judges the issue's own author from the record it is
handed — SHALL NOT read one.

#### Scenario: An unreachable tracker is not a policy refusal

- **WHEN** the identity read cannot reach the tracker
- **THEN** the preflight reports `tracker-unreachable` with decision `unknown` and exit 75, and neither it nor
  the text form reports `author-not-allowlisted`
- **Case**: `policy#preflightReportsAnUnreachableTracker`

#### Scenario: Every write path reports the outage, not a refusal

- **WHEN** a write path's identity read cannot reach the tracker
- **THEN** it exits 75 with `tracker-unreachable` instead of the `author-not-allowlisted` an empty login
  produced
- **Case**: `update#reportsAnUnreachableTrackerInsteadOfARefusal`

#### Scenario: A failed identity read is not an empty login

- **WHEN** the identity read fails in a way the retry seam does not retry, so the read returns a status of its own
- **THEN** the read answers the unreachable status, and the preflight reports `tracker-unreachable` with decision
  `unknown` and exit 75, and neither it nor the text form reports `author-not-allowlisted`
- **AND** the same read, with a login the tracker does name, still answers `allow`
- **Case**: `issues#AFailedIdentityReadIsNotAnEmptyLogin`

#### Scenario: A decision the issue record answers does not depend on the tracker

- **WHEN** `policy.sh check` judges an issue record while the identity read would fail
- **THEN** it decides from the record — an allowlisted author with the opt-in label allowed, a foreign author
  refused — and reads no identity at all
- **Case**: `policy#checkAnswersWithoutAnIdentityRead`
