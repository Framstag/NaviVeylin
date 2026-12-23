## ADDED Requirements

### Requirement: A request waiting on a required check is not the item's block

The close arm SHALL read the request's merge state before it asks the forge to land it, and SHALL record a request whose
only obstacle is a pending required check as `landed: request-open` with the request's number. Such an item SHALL stay
open with its branch, and only a conflicting base, a rejected review or a forge error SHALL block it.

#### Scenario: A pending check is recorded, not blocked

- **WHEN** the request reads `BLOCKED` because a required check is still running
- **THEN** the item records `landed: request-open` with the request's number
- **AND** the item stays open with its branch rather than being recorded blocked
- **Case**: `land#aRequestWaitingOnACheckIsNotABlock`

#### Scenario: A conflicting base is still a block

- **WHEN** the forge refuses the merge because the base conflicts
- **THEN** the item is recorded blocked with the refusal's text
- **Case**: `land#aConflictingBaseIsStillABlock`
