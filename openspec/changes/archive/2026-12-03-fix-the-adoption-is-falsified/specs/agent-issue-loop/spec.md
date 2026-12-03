# Delta — the adoption fact is falsified by three mutations

## MODIFIED Requirements

### Requirement: A closure the run adopted says so

The run's state record SHALL mark a closure the run made by landing a previous attempt's finished branch apart from
one a child worked. `state.sh done` SHALL accept `--adopted yes` and record `adopted: true` beside the `merged`
branch, SHALL refuse any other value before the state is written, and a closure recorded without the flag SHALL
carry the key as `null`. The writer an adoption goes through SHALL pass the flag, and a second account SHALL carry
the fact through the join both ways.

Each of those three sites SHALL carry its own mutation record in `tools/loop/tests/loop-mutations.sh`, naming the
case that reads it, so that removing any one of them — the key a new record is built with, the join arm's write or
the flag the one writer passes — turns that case red. The records SHALL be `1064.1`, `1064.2` and `1064.3`, in the
order the sites answer the case, and the guideline section that states the rule SHALL name all three.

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

#### Scenario: Dropping a site of the fact is noticed

- **WHEN** mutation 1064.1 removes the key a new record is built with, 1064.2 removes the join arm's write, or 1064.3
  removes the flag from the writer both adoption paths go through, and `state#anAdoptedClosureIsRecordedAsOne` is run
- **THEN** the case fails for that site's own reason — the record carrying no `true` where an adoption was recorded,
  a second account carrying the fact onto a record that had none, or a writer counting no flag — and passes again
  once the line is restored
- **Case**: `state#anAdoptedClosureIsRecordedAsOne`
