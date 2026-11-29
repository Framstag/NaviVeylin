# Delta — a closure the run adopted says so

## ADDED Requirements

### Requirement: A closure the run adopted says so

The run's state record SHALL mark a closure the run made by landing a previous attempt's finished branch apart from
one a child worked. `state.sh done` SHALL accept `--adopted yes` and record `adopted: true` beside the `merged`
branch, SHALL refuse any other value before the state is written, and a closure recorded without the flag SHALL
carry the key as `null`. The writer an adoption goes through SHALL pass the flag, and a second account SHALL carry
the fact through the join both ways.

#### Scenario: An adopted closure records the fact beside the merge it took

- **WHEN** `state.sh done 21 --result done --verdict closed --merged-branch fix/issue-21-a-thing --merged-sha def5678
  --adopted yes` writes a closure, `state.sh done 22` writes one without the flag, `state.sh done 22 --adopted yes`
  and `state.sh done 21 --note …` are recorded as second accounts of those two items, and
  `state.sh done 23 --adopted maybe` is attempted
- **THEN** the item 21 record reads `adopted: true` with its merged branch unchanged, the item 22 record carries the
  key with the value `null` until its second account sets it `true`, the item 21 record keeps `true` when its second
  account carries no flag, each item keeps exactly one record, and `--adopted maybe` exits `2` naming the value it
  takes with the state file left byte for byte as it was
- **Case**: `state#anAdoptedClosureIsRecordedAsOne`
