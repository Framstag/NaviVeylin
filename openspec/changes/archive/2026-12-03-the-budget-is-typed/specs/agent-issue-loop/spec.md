## MODIFIED Requirements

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
  and a state under no condition answers `{"decision":"continue","item":<issue>,"reason":""}`
- **Case**: `core#theBudgetDecisionIsOneObject`

#### Scenario: The script that asks prints the object's own answer

- **WHEN** `tools/loop/state.sh next` asks the core
- **THEN** it prints the object's `reason` and returns `LOOP_STOP` on a stop and prints the object's `item` on a
  continue, deriving neither the sentence nor the floor itself
- **Case**: `core#theBudgetDecisionIsOneObject`
