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

A phase whose body leaves the entry's loop SHALL hand back a value instead of taking the edge: `bash` does not carry
`continue` or `break` through a function call, so the owner's function SHALL return `1` for "the next candidate is the
queue's" and `2` for "the run stops", and the entry's site SHALL map that value onto the edge the body stood for. An arm
that keeps the loop's own edge inside its function, or a site that ignores the status it is handed back, SHALL be
refused rather than left to a run whose stop becomes a silent carry-on.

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

#### Scenario: The run enters at the worktree arm, and the edges it took are values

- **WHEN** the entry has reported its pre-screen sites and enters the run's tree, and then each item's start, through
  `tools/loop/worktree-arm.sh`
- **THEN** the arm holds `worktree_phase` and `item_start_phase`, the entry sources the arm and enters it at both
  sites, and `phases.tsv`'s `worktree` row names that file
- **AND** the arm takes no `continue` of its own: it hands back `1` from its three next-candidate arms and `2` from its
  four stops, and the entry's site maps `1` back onto `continue` and `2` back onto `break`
- **Case**: `worktree#theWorktreeAndTheItemStartAreTheArmsOwnBody`

#### Scenario: The run enters at the worker arm, and the arm is the owner's own body

- **WHEN** the entry has entered an item through the worktree arm, reported its `progress item` site and enters the
  worker — the work package, the reference and the prompt rendered beside it, the child, and the step that records the
  child's exit — through `tools/loop/child.sh`
- **THEN** the arm holds `worker_phase`, the entry sources `child.sh` and enters it at that one site, and
  `phases.tsv`'s `item` row at order 4 names that file with the package and the two prompts as what the arm writes
- **AND** the arm emits no `progress` site of its own and takes no edge of the entry's: it leaves the names the arms
  below it read (`worker_report`, `worker_exit`, `events_file`, `item_ledger`, `change_path`, `change_readiness`,
  `started`, `continuation_too_wide`, `continuation_phases`) and returns the child's own status
- **Case**: `run#theWorkerArmIsTheChildsOwnBody`

#### Scenario: The run enters at the continuation arm, and its edges came back as values

- **WHEN** the worker the entry started was ended at its context bound, so this run continues the item itself instead of
  handing it forward, and the chain is below the recorded cap and inside the run's deadline
- **THEN** the entry keeps the chain's own cap — `continuations_done` against `LOOP_ITEM_CONTINUATIONS_MAX` — and enters
  `tools/loop/child.sh` at two sites inside that loop: `continuation_prep`, which reads the run's deadline, takes the
  patch the ended child left, names the step the reading ended on (`worker-continuation` for the stop,
  `worker-checkpoint` for the checkpoint) and renders the continuation's prompt, and `continuation_phase`, which starts
  that child, records its `step A` site and reads the ceiling it ended at
- **AND** the edges the body took are values rather than the entry's: a deadline that has passed, a patch that does not
  apply, no kept patch at all, or a continuation held past the same ceiling come back as `1` from the second body, and
  the entry's site maps that status onto the `break` the body stood for
- **AND** the bodies print the sites the arm printed — the continuation's own `progress item` and the three
  `progress note` verdicts — and leave the names the outcome arms below read (`worker_report`, `worker_exit`,
  `worker_prompt`, `continuation_too_wide`, `continuation_phases`) set in the caller's shell
- **Case**: `run#theContinuationArmIsTheChildsOwnBody`

#### Scenario: The run enters at the empty answer's arm, and its row names the two bodies

- **WHEN** an item's change child exits 0, writes none of the lines the run reads and left its work in the tree, so the
  run asks that phase once more instead of ending the item on the first silence
- **THEN** the entry enters `tools/loop/child.sh` at two sites — `empty_answer_prep`, which reads the three guards and
  the tree, composes the continuation's prompt into `worker-prompt-retry.md` and leaves `empty_answer_ask` as the value
  the site reads, and `empty_answer_phase`, which starts that child into `worker-report-retry.md` and records its
  `step A --name worker-answer-retry` site
- **AND** `phases.tsv`'s `item` row at order 6 names that file, `layout.tsv`'s `child.sh` row carries both names, and
  `shared.tsv` declares them `child.sh` → `run.sh`, so a body renamed in the file its row names reddens a case rather
  than a run
- **AND** the answer the retry writes is the one the arms below the site read (`worker_report`, `worker_exit`,
  `worker_prompt`), and the `pi` fixture stages it as a role of its own — `PI_STUB_REPORT_RETRY`, read for a prompt
  whose name ends `-retry`
- **Case**: `run#theEmptyAnswerArmIsTheChildsOwnBody`
