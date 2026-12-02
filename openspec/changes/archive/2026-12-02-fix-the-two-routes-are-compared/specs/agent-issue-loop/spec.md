# Delta — the two routes an item is read against are compared

## ADDED Requirements

### Requirement: The run reads the worker's route and the reviewer's reading set against each other

The reviewer's report SHALL state the guideline sections its reading set derived, one `LOOP-ROUTE: <doc> §<id>` line per
section, in the form the worker's report block carries. Once the round's answer has arrived the run SHALL compare the
two sets and SHALL record the comparison as `metrics.routeDivergence`, and it SHALL print it in the item's row of the
per-item table beside the verdict. The comparison SHALL NOT change the item's outcome: a divergence is a fact for the
reader, and a divergent item closes over a round that passed.

A report that states no route, and a comparison that was never taken, SHALL leave `metrics.routeDivergence` null and
print nothing — a silence SHALL NOT read as an agreement.

#### Scenario: A divergent route is printed beside the verdict

- **WHEN** the worker's report states two sections of two documents and the reviewer derived one of them and a second
  that the worker did not name, and the round passed
- **THEN** `run#aDivergentRouteIsPrintedBesideTheVerdict` fails before the change and passes after it, the item closes,
  and its row carries both sets, as `worker <ids> · reviewer <ids>`

#### Scenario: Two answers that agree print nothing

- **WHEN** the two reports state the same set, or one of them states none
- **THEN** the row of that item carries no route line, and the item closes as it did before
