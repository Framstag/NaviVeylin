## ADDED Requirements

### Requirement: The run starts the first ready item in queue order

The run SHALL take the item it starts next from the queue's **ready** items, in the queue's own order: a queued item
is ready when no `.live[]` row of it carries a `lock`, a held item SHALL be skipped and SHALL stay in the queue, and
a queue with no ready item SHALL stop the run with a sentence that says what it is waiting for. The run SHALL start
nothing while the work in flight reaches the bound the profile records (`LOOP_MAX_IN_FLIGHT`) over the open pull
requests the profile's own command counts (`LOOP_OPEN_PRS_CMD`), and the sentence that stops it SHALL name that
figure. A profile that records no bound SHALL read as no bound, so the head of the queue is next when nothing is
held.

#### Scenario: A held item is skipped and the order of the queue survives it

- **WHEN** the queue is 21, 22, 23 in that order and item 21 has been started, so its `.live[]` row carries a `lock`
- **THEN** the tick answers 22, item 21 stays in the queue, and item 23 is not considered
- **Case**: `run#oneItemOrderIsFixed`

#### Scenario: A queue whose items are all in flight stops the run

- **WHEN** every queued item carries a `.live[]` lock
- **THEN** the tick starts nothing and exits 3 with a sentence saying that every queued item is in flight
- **Case**: `run#oneItemOrderIsFixed`

#### Scenario: The bound on work in flight stops the run

- **WHEN** the open pull requests reach `LOOP_MAX_IN_FLIGHT`
- **THEN** the tick starts nothing, exits 3, and its sentence names `LOOP_MAX_IN_FLIGHT` and the count it compared
- **Case**: `run#oneItemOrderIsFixed`
