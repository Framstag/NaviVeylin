## ADDED Requirements

### Requirement: A round's two route sets are compared, and their difference is printed

A review round SHALL carry two route sets: the worker report's own `LOOP-ROUTE: guidelines/<doc>.md §<id>` lines, and
the reading set the reviewer derived with `tools/check-rule-routes.sh --diff`. Once the round's answer has arrived the
run SHALL compare the two as sets and, where they differ, record one line naming both sides as the item's
`metrics.routeDivergence` and print it beside the report's route count. A difference SHALL NOT decide the item.

#### Scenario: Two sets that differ are recorded and printed, and the item still closes

- **WHEN** a round's reviewer names `guidelines/Backlog.md §7` while the worker report names `§5`, and the round's
  verdict is `PASS` with no blocking finding
- **THEN** the item closes as `done`, its record carries `metrics.routeDivergence` as `worker §5 · reviewer §7`, and the
  report prints `route divergence: 1 of 1 reviewed item(s) · #<i> worker §5 · reviewer §7` beside the route count
- **Case**: `run#aDivergentRouteIsPrintedBesideTheVerdict`

#### Scenario: Two sets that agree, or a side that names none, records nothing

- **WHEN** the two sets name the same sections, or one of the two reports carries no `LOOP-ROUTE:` line at all
- **THEN** the record holds `metrics.routeDivergence` as `null` and the report prints no divergence line, so a `0` never
  stands for the comparison nobody made
- **Case**: `run#aDivergentRouteIsPrintedBesideTheVerdict`

#### Scenario: The reviewer's answer names the set it graded by

- **WHEN** the reviewer prompt skeleton is read at the step that derives the reading set
- **THEN** it carries the anchored line `LOOP-ROUTE: guidelines/<doc>.md §<id>` and names
  `tools/check-rule-routes.sh --diff` as the derivation the set comes from
- **Case**: `prompt#thePhasePromptsCarryTheirOwnRoute`