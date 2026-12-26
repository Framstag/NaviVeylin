# agent-issue-loop delta

## ADDED Requirements

### Requirement: The yield line prices a landing

Every ending that prints the yield line — the report's three endings and the live `show`'s `progress` line — SHALL
carry `tokens per landed item X` after `of which adopted M`, printed in Mtok: `X` the run's own items' tokens
(`input`, `output`, `cacheRead`, `cacheWrite`) divided by `closed`, or `-` where the run landed nothing or reported no
tokens. It SHALL be read from the state the report already reads, never a second record, a model's report or a
tracker.

#### Scenario: A run whose spend is known prices each landing

- **WHEN** a state holds two items whose event streams report 1 000 000 tokens each, the first closed and the second
  blocked, so the run printed `closed 1` and spent 2 000 000 tokens over its own items
- **THEN** the yield line reads `… of which adopted 0 · tokens per landed item 2 Mtok`, the run's own items' tokens
  (the same sum the item table's `tokens` column and the `by epic:` line use) divided by its one closure and not the
  closed item's own spend
- **THEN** the live `show`'s `progress` line carries the same clause beside the same counts, so the two readers of one
  fact say the same thing
- **Case**: `report#theYieldLinePricesALanding`

#### Scenario: A run that landed nothing prices no landing

- **WHEN** a run's items ended without a closure — one skipped — while their event streams report spend
- **THEN** the yield line reads `tokens per landed item -`, the dash a figure nobody measured carries, and never the
  `0` a sum of nothing would read as, because a dash means *not measured* and a zero means a measurement of nothing
- **Case**: `report#aRunThatLandedNothingPricesNoLanding`
