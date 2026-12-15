## ADDED Requirements

### Requirement: The `too-wide` verdict is a counted surface, not a judgement

The worker's eligibility gate SHALL decide whether a change is wider than one child by a count, not by an estimate: the census of the rule it touches (`tools/look.sh '<the rule>'`) names the sites, and the change fits only while that count is no more than a tenth of the turns the worker role is given (`LOOP_CHILD_TURNS_MAX_WORKER`). A surface past that bound SHALL be refused `too-wide`, carrying the count and the split it proposes.

#### Scenario: A surface past the child's turns is refused with the split it proposes

- **WHEN** the census the worker took names more sites than a tenth of the turns the worker role is given, one site
  being ten turns of a child — the read it owes, the edit, its own case and the correction a red case asks for
- **THEN** the item is skipped `too-wide`, and the skip's record carries `surface: <n> sites over <m> files against
  <t> turns` beside the command that printed the count
- **AND** the record carries the split the child proposes — each child named, the sites of the census it takes, and
  the epic the children are filed under — so a later run refiles the item as those children instead of paying for
  the same refusal again
- **Case**: `prompt#theTooWideRowCountsTheSurfaceBeforeTheVerdict`
