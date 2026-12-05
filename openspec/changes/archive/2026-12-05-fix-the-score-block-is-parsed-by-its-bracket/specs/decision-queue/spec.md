## MODIFIED Requirements

### Requirement: An option states what the owner gets, whether it solves it, and its risk

Every option an answer lays out SHALL state the deliverable it produces, whether it closes the observation the item
states — full, partial or no, with the residue named — and the observable that would show it worked. It SHALL also
state, in one word, the **outcome** the score block reads it under: one of `full`, `recounts`, `partial` or `no`, the
same reading as its verdict line said in the vocabulary the block's brackets use. Its risk SHALL be a level with the
clause that sets it, plus what happens if it is wrong and unnoticed, who it hits, whether it can be undone and what
would catch it. Deciding nothing SHALL be priced beside the options and SHALL carry an outcome of its own.

#### Scenario: An option states what the owner ends up with

- **WHEN** an option is laid out for the owner
- **THEN** it states the deliverable in the owner's words, before the mechanism that produces it
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: An option says whether the observation is closed

- **WHEN** an option is laid out
- **THEN** it says full, partial or no, and names what remains broken, parked or asked
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: An option names the outcome its number is bracketed by

- **WHEN** an option is laid out
- **THEN** its block carries an `Outcome` line holding one of `full`, `recounts`, `partial` or `no`, the word the
  score block's own row repeats
- **AND** the skeleton a reader fills carries that line, and the sheet's rule document names it
- **Case**: `decisions#everyOptionCarriesAScore`

#### Scenario: A risk is a level with its clause and the four fields

- **WHEN** an option's risk is stated
- **THEN** it carries the level, the clause that sets it, what happens if it is wrong and unnoticed, who it hits,
  whether it can be undone and what would catch it
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

#### Scenario: Deciding nothing is priced

- **WHEN** the options' risks are compared
- **THEN** a row for deciding nothing carries what continues while the item waits
- **Case**: `decisions#everyOptionSaysWhatTheOwnerGetsAndWhatItRisks`

### Requirement: An option carries a score, and the deltas between options are readable

Every option the sheet offers SHALL carry an integer score from 0 to 10, read off the criteria the sheet already
states and never averaged from its two views, and the sheet SHALL end in one **marked** block — the line
`<!-- decision-scores -->` above a table of option, points, outcome and anchor — so the numbers are found rather than
guessed at as "the last table". Each row's outcome SHALL be one of `full` (8–10), `recounts` (6–7), `partial` (4–5)
or `no` (0–3), the rubric's own brackets, and the row's number SHALL fall inside the bracket its outcome names: a
number outside it SHALL make the sheet invalid, SHALL escalate the item rather than answer it, and SHALL name the row,
the number and the bracket. A row SHALL carry the clause behind its number, and one carrying none SHALL escalate the
same way. The recommended option SHALL hold the highest score, `do nothing` SHALL be scored on the same scale, and no
row SHALL carry a number without the clause behind it. A sheet carrying no marked block SHALL answer exactly as it
stands: the block is how a sheet becomes parseable, never a condition on answering an item.

#### Scenario: Every option is scored, and deciding nothing is one of them

- **WHEN** the sheet presents three options and the fourth outcome
- **THEN** each row carries an integer from 0 to 10 in the score table
- **AND** `do nothing` is one of the rows, on the same scale
- **Case**: `decisions#everyOptionCarriesAScore`

#### Scenario: The deltas are read, and the recommendation holds the highest score

- **WHEN** the sheet's rows are compared
- **THEN** a gap of one point is a tie that names the clause breaking it, a gap of two or three is "clearly worse",
  and a gap of four or more says the row was carried rather than offered
- **AND** a rejected option scoring higher than the recommendation is refused, with the half that moved named
- **Case**: `decisions#theScoreTableReadsItsDeltas`

#### Scenario: The score is read off the sheet's own columns, never averaged from its two views

- **WHEN** a row's number disagrees with the option's own verdict line, risk or strategic reading
- **THEN** the number changes rather than the columns
- **AND** the two views stay two views, with no average of them called a score
- **Case**: `decision-queue#everyOptionCarriesAnExampleAndTwoViews`

#### Scenario: The marked block is read row by row

- **WHEN** a sheet's last block is preceded by `<!-- decision-scores -->` and carries one row per option with its
  points, outcome and anchor
- **THEN** the block's reader prints one row per option with the points and the outcome that row names
- **AND** it prints the count of valid rows, so a caller reads the numbers instead of re-parsing the table
- **Case**: `decisions#theScoreBlockIsParsed`

#### Scenario: A number outside its own bracket escalates rather than answers

- **WHEN** a row names `partial` and carries `9`, a number outside that outcome's 4–5
- **THEN** the sheet is invalid, the reader escalates instead of answering the item, and its message names the row,
  the number and the bracket its own columns imply
- **Case**: `decisions#aNumberOutsideItsBracketEscalates`

#### Scenario: A sheet carrying no block still answers

- **WHEN** a sheet written before the block existed, or laid out by a reader that writes none, is checked
- **THEN** it is not refused, and the reader says the sheet answers as it stands
- **Case**: `decisions#aSheetWithoutTheBlockStillAnswers`
