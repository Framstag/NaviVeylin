## ADDED Requirements

### Requirement: The engine's phases are declared in a table

`tools/loop/phases.tsv` SHALL sit beside `tools/loop/layout.tsv` and carry one row per line the entry prints with
`progress`, in the entry's own order, with `note` excluded: `name` (the word the entry prints as the event kind),
`owner` (the engine script whose body performs the phase), `reads`, `writes`, `statuses` (the `events.tsv` kinds the
site records) and `order` (the site's position among the entry's phase lines, counted from 1 with `note` excluded). A
row SHALL be identified by `name` and `order` together, because `item` and `commit` each report more than one site, and
an owner SHALL be a file that holds a function of its own and SHALL NEVER be the entry. The table SHALL be a
declaration only: no line of `tools/loop/run.sh` moves because of it, so a wrong row reddens a case and never a run.
Three cases SHALL police it, read in both directions.

#### Scenario: A phase line with no row is refused

- **WHEN** the entry prints eleven phase lines and the table carries ten rows
- **THEN** `driver#everyEngineScriptIsInTheTable` refuses with the two counts, and a row whose owner is the entry, a
  script the engine does not have or a file `layout.tsv` does not carry is refused by the row's own name
- **Case**: `driver#everyEngineScriptIsInTheTable`

#### Scenario: A phase is owned by a file that holds its body

- **WHEN** a row names an owner whose `layout.tsv` row carries no function, such as a script that assigns only
- **THEN** `driver#anOwnedFunctionIsInItsOwnersFile` refuses it, naming the phase and the file it names
- **Case**: `driver#anOwnedFunctionIsInItsOwnersFile`

#### Scenario: A row's order names the site it stands for

- **WHEN** a row carries an order that is not its own position in the table, or a name the entry prints at another
  site
- **THEN** `driver#theSourceOrderIsDeclared` refuses by the position and the order the row carries, or by the position
  and the kind the entry prints there
- **Case**: `driver#theSourceOrderIsDeclared`
