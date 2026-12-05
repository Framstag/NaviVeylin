## MODIFIED Requirements

### Requirement: The engine's phases are declared in a table

`tools/loop/phases.tsv` SHALL sit beside `tools/loop/layout.tsv` and carry one row per line the entry prints with
`progress`, in the entry's own order, with `note` excluded: `name` (the word the entry prints as the event kind),
`owner` (the engine script whose body performs the phase), `reads`, `writes`, `statuses` (the `events.tsv` kinds the
site records) and `order` (the site's position among the entry's phase lines, counted from 1 with `note` excluded). A
row SHALL be identified by `name` and `order` together, because `item` and `commit` each report more than one site, and
an owner SHALL be a file that holds a function of its own and SHALL NEVER be the entry. The table SHALL be a
declaration only: no line of `tools/loop/run.sh` moves because of it, so a wrong row reddens a case and never a run.
Three cases SHALL police it, read in both directions.

A phase's body SHALL live in the file its row names, and the entry SHALL keep the `progress` site that reports it: the
phase's work runs in the owner's function and the entry prints the phase, the owner handing back the value the site
needs. A phase whose body runs in the entry SHALL be a row whose owner misdirects, and a phase whose body reports
itself SHALL leave its row with no site — the entry's `progress` lines are the sites the table is read against, so both
shapes are refused rather than merely undescribed.

#### Scenario: A phase line with no row is refused

- **WHEN** the entry prints eleven phase lines and the table carries ten rows
- **THEN** `driver#everyEngineScriptIsInTheTable` refuses with the two counts, and a row whose owner is the entry, a
  script the engine does not have or a file `layout.tsv` does not carry is refused by the row's own name
- **Case**: `driver#everyEngineScriptIsInTheTable`

#### Scenario: A phase is owned by a file that holds its body

- **WHEN** a row names an owner whose `layout.tsv` row carries no function, such as a script that assigns only
- **THEN** `driver#anOwnedFunctionIsInItsOwnersFile` refuses it, naming the phase and the file it names — and a file
  whose row owns a function is the row's business, so the pre-screen's owner is the file that holds `pre_screen`
- **Case**: `driver#anOwnedFunctionIsInItsOwnersFile`

#### Scenario: A row's order names the site it stands for

- **WHEN** a row carries an order that is not its own position in the table, or a name the entry prints at another
  site
- **THEN** `driver#theSourceOrderIsDeclared` refuses by the position and the order the row carries, or by the position
  and the kind the entry prints there
- **Case**: `driver#theSourceOrderIsDeclared`

#### Scenario: The run enters at the pre-screen arm and pays no earlier phase

- **WHEN** every item the pre-screen can see awaits a decision, so the pre-screen answers `3` and the arm's own
  "nothing eligible" verdict ends the run
- **THEN** the entry prints both `pre-screen` sites, the second carrying the `3` the arm handed back, no worktree and no
  agent process exist, the run records its own end once, the queue it wrote holds no item, and the state keeps the base
  the arm re-read
- **Case**: `prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible`
