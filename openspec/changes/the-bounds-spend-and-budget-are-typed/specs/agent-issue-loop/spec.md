## ADDED Requirements

### Requirement: A decision the run takes between items is one object

The question the run asks between two items — may another one start, and if not, why — SHALL be answered by the
protocol's core as one JSON document carrying `decision`, `reason`, `item` and `resumeAt`, computed from the item cap,
the deadline, the queue, the refusal streak and the remaining-time floor. `reason` SHALL name the condition that fired
and the numbers it fired on, `item` SHALL be the candidate a `continue` hands out, and `resumeAt` SHALL carry the
instant a stop resumes from where the run recorded one. The script that asks SHALL print that object's own `reason` or
`item` and return the status its `decision` earns; it SHALL NOT decide a stop by comparing a sentence it built, and
SHALL NOT derive the floor a second time.

#### Scenario: Every stop condition and the continue case answer one object

- **WHEN** the core is asked for the decision over a state at the item cap, one past its deadline, one with an empty
  queue, one carrying the recorded number of refusals in a row, one whose measured floor is above the time left, and
  one with no measurement at all
- **THEN** each stop answers `{"decision":"stop","reason":<the condition and its numbers>,"item":null,"resumeAt":…}`,
  the run's own `next` prints exactly that reason and returns the stop status, and a state under no condition answers
  `{"decision":"continue","item":<issue>,"reason":null}` without deriving anything the core did not answer
- **Case**: `core#theBudgetDecisionIsOneObject`
