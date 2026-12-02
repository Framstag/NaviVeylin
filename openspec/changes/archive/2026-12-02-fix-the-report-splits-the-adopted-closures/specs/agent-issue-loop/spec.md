# Delta — the report says which of its closures the run adopted

## ADDED Requirements

### Requirement: The report says which of its closures the run adopted

Every reader that counts a run's closures SHALL say which of them the run adopted rather than worked: the yield line
SHALL read `closed N · of which adopted M`, printed by the report's three endings, by the run report and by the live
`show`, and the item table's outcome column SHALL read `adopted` for a closure whose record carries `adopted: true`.
`M` SHALL be counted from that recorded field and SHALL NOT be derived from a closure's spend, and a record that
carries no `adopted` key SHALL report `of which adopted 0` and keep reading `done` in its outcome column.

#### Scenario: A run with one authored and one adopted closure prints both counts

- **WHEN** a state holds two closures, the first worked by the run and the second landed from a branch an earlier
  attempt left (`done --adopted yes`), and the report, the run report and the live `show` are read over it
- **THEN** all three print `closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0 · cut 0 · of which adopted 1`, and the
  adopted closure's row reads `adopted` where the authored one's reads `done`
- **Case**: `report#anAdoptedClosureSaysSo`

#### Scenario: A record that records no adoption keeps today's reading

- **WHEN** the `adopted` key is removed from every item of a state that holds the same two closures and the report is
  read over it
- **THEN** the yield line reads `of which adopted 0` — the split is counted from the field and never guessed from a
  closure's missing spend — and both rows read `done` as they did before the field existed
- **Case**: `report#anAdoptedClosureSaysSo`

#### Scenario: Dropping a reader is noticed

- **WHEN** the derivation at `tools/loop/report.sh:152`, the split in the `state.sh` count lines, or the row's
  outcome column is removed and the case is run
- **THEN** the case fails naming the reader that lost its split
- **Case**: `report#anAdoptedClosureSaysSo`
