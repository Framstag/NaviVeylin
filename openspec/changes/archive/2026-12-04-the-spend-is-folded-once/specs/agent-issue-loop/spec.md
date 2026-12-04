# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: An item's spend is folded once, by the one typed core

The spend of an item's children SHALL be read from one fold of its event stream by the one typed core, and no script
SHALL re-sum that stream itself. The answer SHALL carry a rotation marker when the stream was rotated, because a
rotated stream's figures are a lower bound.

#### Scenario: The spend is folded once

- **WHEN** an item's event stream is folded
- **THEN** one answer carries turns, tokens, the context worst case, tool calls, the per-role and per-phase split and the share after the item's first gate, and the report's lines are byte-identical
- **Case**: `core#theSpendIsFoldedOnce`

#### Scenario: A rotated stream is a lower bound

- **WHEN** the stream was rotated during the item
- **THEN** the spend answer names the rotation and the report's line carries that note rather than a silently smaller maximum
- **Case**: `core#aRotatedStreamIsALowerBound`
