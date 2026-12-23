# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: An item the tracker does not answer for is unknown, not the end of the run

A read of the item a run is about to work SHALL be read the way the pre-screen reads the same seam's same failure:
as an *unknown* about that item, never as a verdict about the run. When the read fails, the run SHALL record the
item — `blocked`, with the verdict `unreadable` and the CLI's own words — and SHALL continue with the next candidate
in its queue, and SHALL NOT end on that read. The failure it records is the one the seam handed back — a refusal the
seam passes through without retrying, or a transport failure it retried and reported as `tracker-unreachable` — and
such a record SHALL NOT take a place in the refusal streak the run's own `next` reads
(`LOOP_REFUSAL_STREAK_STOP`, `tools/loop/loop.conf`; 4 in this tree): the streak predicts an item that reached a gate,
a provider and a tree, and an unreadable item reached none of them. A tracker that answers nothing therefore SHALL
walk the queue at one failed read per item and end on `queue empty`, its records naming the outage, and never on the
first item's socket.

#### Scenario: An unreadable item is recorded and the queue moves on

- **WHEN** the tracker fails the read of the item the run selected, with a failure the seam passes through rather than
  retries
- **THEN** the run records that item `blocked` with the verdict `unreadable` and the CLI's own words in the record,
  prints what the CLI said, and ends on its own item bound rather than on that read
- **Case**: `run#anUnreadableItemIsNotTheEndOfTheRun`

#### Scenario: An unreadable block is no refusal in the streak

- **WHEN** the last N records of a run are `blocked` with the verdict `unreadable`, and N is the streak the run's
  configuration stops on (`LOOP_REFUSAL_STREAK_STOP`), and a candidate is left in the queue
- **THEN** `state.sh next` hands that candidate out and exits 0, because a block no child ever started is no evidence
  about the gate, the provider or the tree the next item would reach
- **Case**: `state#anUnreadableTrackerIsNoRefusal`

#### Scenario: A refusal after an unreadable block still forms the streak

- **WHEN** an unreadable block is followed by the configured number of `blocked` records that carry no `unreadable`
  verdict and no `bound` stop reason
- **THEN** `state.sh next` stops with exit 3 and names the count it read, because the walk an outage caused is not a
  refusal and the refusals after it still are
- **Case**: `state#anUnreadableTrackerIsNoRefusal`
