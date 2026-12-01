## ADDED Requirements

### Requirement: A review round the reviewer's bound ended on a green gate is the item's delivery

A review round the reviewer's own spend bound ended SHALL NOT be the item's cut when the tally the round's tree was
measured by is green and the round's report carries no `BLOCKING:` finding. It SHALL be the item's delivery: the branch
SHALL be landed and the item closed (`status/fixed-by`) as a round that answered leaves it, the record SHALL keep the
round's verdict, and no cut SHALL be written on the branch the run landed.

The closure SHALL name the bound the round ended at — the key that fired and the figure it reached, quoted from the
child's own `LOOP-TIMEOUT` line — in the item's own record and in the closure comment, because a closure that keeps it
out of its account reads as a review that finished.

It SHALL NOT raise a bound, SHALL NOT land a tally that is red or unknown, and SHALL NOT close an item whose review
named a finding: a red or unmeasured tally, or one `BLOCKING:` line, leaves the round the cut it is and the item open.

#### Scenario: A bound-ended round over a green tree lands the item

- **WHEN** an item's review round ends at the reviewer's turn bound, its gate answered `failures=0 errors=0`, and its
  report names no `BLOCKING:` finding
- **THEN** the item is landed and closed with `status/fixed-by`, its record names the bound the round ended at and
  keeps the round's verdict, the closure comment carries the bound beside the reason, and the branch carries no
  `review-round-<n>-cut.md`
- **Case**: `run#aGreenCutIsTheItemsDelivery`

#### Scenario: The same round with a finding named stays the item's cut

- **WHEN** a review round ends at the reviewer's turn bound over the same green tally and its report carries one
  `BLOCKING:` line
- **THEN** the item is recorded `cut` with `bound` as its stop reason, nothing is closed on it, and the branch keeps the
  cut its next run resumes from
- **Case**: `run#aGreenCutIsTheItemsDelivery`
--- /dev/null
