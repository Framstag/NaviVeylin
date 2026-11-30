## ADDED Requirements

### Requirement: A scan over a cases file reads the file's own lines, not the text a fixture writes

A reader of a cases file SHALL count a `case_<group>_<Name>() {` line as a body only where the cases file's own shell
runs it, and SHALL skip the lines a here-document or a quoted assignment holds, which are the text of a nested suite
that fixture writes. The tool that moves a group SHALL carry that one scan in both of its readers — the list it prints
and the pass that writes the group's file — so the ids it prints are the ids the suite declares, no id answers from
more than one file, and a group whose bodies stand partly in a fixture's text moves its own bodies to its own file
while the text that writes the nested suite keeps its `case_` lines.

#### Scenario: A body written inside a fixture's text is not an id

- **WHEN** `tools/loop/tests/split-cases.sh --list` reads a cases file whose own shell runs `case_alpha_One` and
  `case_beta_Two`, writes `case_alpha_Nested` inside a here-document it hands to a nested suite, and holds a second
  `case_alpha_One` inside a quoted assignment — and the group `alpha` is then moved into
  `tools/loop/tests/cases/alpha.sh`
- **THEN** `--list` prints exactly `alpha#One` and `beta#Two`, one line each, with neither the here-document's
  `alpha#Nested` nor a second `alpha#One` among them, the move exits 0 and writes `case_alpha_One`'s body to
  `tools/loop/tests/cases/alpha.sh` — the here-document that body carries arriving there intact, its own
  `case_alpha_Nested()` line uncut and its `}` no end of a block — while the quoted assignment stays in the cases file
  with its own `case_alpha_One()` line, `--list` after the move prints the same two ids, and on this tree
  `tools/loop/tests/split-cases.sh --list` prints the ids `tools/loop/tests/loop-selftest.sh --list` declares
- **Case**: `driver#aFixturesTextIsNotACaseBody`
