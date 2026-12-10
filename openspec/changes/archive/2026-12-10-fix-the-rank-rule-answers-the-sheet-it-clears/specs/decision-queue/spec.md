## ADDED Requirements

### Requirement: A sheet's rank verdict is read from the profile, not from the sheet's reader

`tools/issues/decision-sheet-check.sh` SHALL print, as its **last** line, one rank verdict about the sheet:
`auto-answer: fires — <option> outcome=<outcome> points=<n> runner-up=<n> delta=<n>` or `auto-answer: none — <clause>`.
The thresholds SHALL come from the project profile's `decisionScores.autoAnswer`: the points a winner must carry, the
margin it must hold over the runner-up, the floor a row must reach before it counts as a contender, and the outcomes
the rule may perform. No skill SHALL restate those numbers — each SHALL cite the key. A profile carrying no such
section, or a value left empty, SHALL be named in the verdict as answering nothing, and the line SHALL NOT change the
reader's exit code.

#### Scenario: A project that has not earned the threshold answers as it does today

- **WHEN** the profile carries no `decisionScores.autoAnswer` section and the sheet is decisive
- **THEN** the verdict names the missing section rather than reporting a close sheet, the reader exits 0, and the
  sheet is presented
- **Case**: `decisions#aProfileWithoutTheSectionAnswersNothing`

#### Scenario: A sheet with no score block is answered as it stands

- **WHEN** a sheet carries no `<!-- decision-scores -->` block
- **THEN** the verdict names the absent block, the exit code stays 0, and the sheet is presented exactly as the
  answer path presents it today
- **Case**: `decisions#aSheetWithoutTheBlockStillAnswers`

### Requirement: The rule fires only on a sheet that agrees with itself and names the row it recommends

The verdict SHALL be `fires` only where the score block agrees with itself, the winner clears `winner`, the runner-up
reaches `runnerUpFloor`, the margin reaches `delta`, the outcome the sheet's `<!-- recommend: <outcome> -->` line names
is one the profile's `outcomes` enables, and the row read as the winner is the row the sheet's own
`**Recommendation: <option>**` line names. Every other reading SHALL be `none` with a clause naming what was read —
including a recommendation that names another row, and a sheet that states no recommendation line at all.

#### Scenario: A decisive sheet is answered by the rule

- **WHEN** a sheet carries `<!-- recommend: park -->`, `**Recommendation: A**` and rows `A | 9 | full` and
  `B | 5 | partial`, and the profile records `winner: 8`, `delta: 2`, `runnerUpFloor: 4`,
  `outcomes: ["park", "retire"]`
- **THEN** the verdict is `auto-answer: fires — A outcome=park points=9 runner-up=5 delta=4 (winner>=8 delta>=2
  runner-up>=4)` and the reader exits 0
- **Case**: `decisions#theRuleAnswersTheSheetThatClearsIt`

#### Scenario: A margin short of the delta names the margin it read

- **WHEN** that sheet's rows are `A | 8 | full` and `B | 7 | recounts` against the same profile
- **THEN** the verdict is `auto-answer: none — the winner holds 1 over the runner-up, below the margin 2` and the
  sheet is presented, so a fork a hair apart stays the owner's
- **Case**: `decisions#theRuleNamesTheMarginItFellShortOf`

#### Scenario: A padded weak row buys no margin

- **WHEN** that sheet's rows are `A | 9 | full` and `B | 3 | no` against the same profile
- **THEN** the verdict is `none`, its clause names the contender floor the runner-up fell below, and no answer is
  written by the rule
- **Case**: `decisions#theRuleCountsNoContenderBelowItsFloor`

#### Scenario: An outcome the profile holds back is the owner's

- **WHEN** a decisive sheet recommends `continue` while the profile's `outcomes` names `park` and `retire` only
- **THEN** the verdict is `none`, its clause names the outcome the rule withheld, and the sheet is presented
- **Case**: `decisions#theRuleHoldsBackAnOutcomeTheProfileDoesNotEnable`

#### Scenario: A transition is not read off another row's win

- **WHEN** a sheet's rows are `A | 9 | full` and `B | 5 | partial` while its `**Recommendation: B**` line names the
  row that did not win
- **THEN** the verdict is `none`, its clause names both rows, and the fork is the owner's
- **Case**: `decisions#theRuleDoesNotReadATransitionOffAnotherRowsWin`

### Requirement: A fired verdict is answered without a question, and records the arithmetic it rests on

Where the verdict is `fires` for an outcome the profile enables, the sheet SHALL be answered through
`tools/issues/answer.sh` without being presented for a choice, and the answer's decision text SHALL carry the reader's
`row:` lines and its verdict line, so a person reproduces the decision from the comment. Where the verdict is `none`,
and for every sheet the reader refuses for contradicting itself, the sheet SHALL be presented with that clause as
today. The checker SHALL remain a reader: it SHALL write no answer, no comment and no label.

#### Scenario: The answer carries the rows that made it fire

- **WHEN** the verdict is `fires` for `park` and the answer is written
- **THEN** the answer comment's decision text holds each `row: <option> points=<n> outcome=<o>` line and the
  `auto-answer: fires — …` line itself, and no marker beyond those the answer verb already writes is introduced
- **Case**: `decisions#theRuleAnswersTheSheetThatClearsIt`
