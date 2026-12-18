## ADDED Requirements

### Requirement: A red gate ends the item while a reviewer's refusal buys a rework round, so a finished change with one structural error 

A red gate ends the item while a reviewer's refusal buys a rework round, so a finished change with one structural error is blocked instead of repaired


#### Scenario: aCloseOverARedGateIsWaivedOrBlocked

- **WHEN** the state the item names is present
- **THEN** the change this item names holds
- **Case**: `run#aCloseOverARedGateIsWaivedOrBlocked`

#### Scenario: aRedGateIsBlockedByTheTail

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `run#aRedGateIsBlockedByTheTail`

#### Scenario: claimedGateWithoutEvidenceIsBlocked

- **WHEN** the case is exercised
- **THEN** it answers as the item's record states
- **Case**: `run#claimedGateWithoutEvidenceIsBlocked`

