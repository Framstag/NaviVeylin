# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: An item's spend is read beside the outcome the run recorded

`tools/loop-spend.py` SHALL read each item's `result`, `verdict` and `attempts` from the run's state records
(`runs/*.json`, `run.json`) and join them onto the item's row, in `--json`'s `perItem` and `byOutcome` and in one
`LOOP-SPEND-OUTCOME` line and table row per result, whose fresh share is
`(input + output) / (input + output + cacheRead)`. An item no record names is `unknown` with `0` attempts.

#### Scenario: The fresh share is printed against the outcome, on arithmetic the fixture fixes

- **WHEN** two items sit under one loop directory — `500` with one turn of input 200, output 200 and cacheRead 9 600,
  `501` with one turn of input 0, output 100 and cacheRead 9 900 — and the run records name `500` `done` and `501`
  `blocked`
- **THEN** the `done` row reads `items=1 fresh=400 billed=10000 share=4`, the `blocked` row reads
  `items=1 fresh=100 billed=10000 share=1`, and `--json`'s `byOutcome.done` holds the same four figures
- **Case**: `spend#theOutcomeJoinsTheFreshShare`

#### Scenario: An item's attempts are the run records that carry its result

- **WHEN** the records hold `500` once `blocked` and later `done`, and `501` once `blocked`
- **THEN** `byOutcome.done.attempts` reads `2` and `byOutcome.blocked.attempts` reads `1`, so attempts are counted from
  the run's records and not from the item's sessions or rounds
- **Case**: `spend#anItemsAttemptsAreItsRunRecords`

#### Scenario: The latest record answers the item

- **WHEN** those two records both name `500` and the later one says `done` / `closed`
- **THEN** `perItem`'s row for `500` reads `result=done verdict=closed`, so a reworked item is published as what it
  ended as rather than as what it was at its first attempt
- **Case**: `spend#theLatestRunRecordAnswersTheItem`
