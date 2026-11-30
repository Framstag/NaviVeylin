# Design — one scan, two readers, and the two shapes of nested text

## The defect in one sentence

The tool counts a `case_<group>_<Name>() {` line as a body wherever it stands in the file, so the bodies a nested
suite's fixture writes as text (`<<'CASES'` … `CASES`, and `STUB_SELECTION_CASES='…'`) are read as this file's cases.

## The fix

One `awk` scan, carried by the tool once and used by both of its readers: `ids_of`, and the pass that writes each
selected block to its group file and every other line to the remainder. The scan reports whether the line it is on
belongs to the file's own shell or to nested text, in three states:

- `hd` — the terminator of a here-document opened by a line carrying `<<`, with `<<-` and a quoted or bare word: the
  state machine the suite's own scan already carries at `tools/loop/tests/loop-selftest.sh:548-560`;
- `sq` — a quoted assignment (`NAME='…`) that does not close on the line it opens, closed by the first line whose last
  character is `'`. The four `stub#owns*` bodies are written that way, and a shell runs none of their text.

A line the scan calls nested starts no block and closes none: the pass writes it, and only a `}` at the file's own
level ends a block. That one rule is what stops the pass cutting a fixture's string out of the text that writes it.

`ids_of` prints an id for a nested-free `case_…() {` line and nothing else. It is the same predicate the pass uses, and
`ids_of` is the only place the id's spelling is derived, so the tool's list and its move cannot disagree.

## Blast radius

- `tools/loop/tests/split-cases.sh` — the scan as one shared `awk` prelude, and the two call sites. No option, no
  output line and no exit code changes: `--list`, `--case-files`, `--dry-run` and the move keep their shape, and a
  tree whose cases files hold no nested text is scanned exactly as before.
- `tools/loop/tests/loop-cases.sh` and `tools/loop/tests/loop-case-index.sh` — the new case, its row, its arm and its
  fixture.
- `guidelines/Backlog.recipes.md`, the section "The gate and its suite" — the sentence that names the rule.
- The suite's own scan (`tools/loop/tests/loop-selftest.sh:548-571`) is untouched: it skips here-documents already, and
  it exempts the four `stub#owns` ids by name rather than reading the string they stand in. The tool cannot use a name
  exemption — it prints a list that a move consumes, and an id exempted by name would be a body no move could reach.

## Rollback

Reverting the change restores the file byte for byte; the tool writes only inside the tree it is pointed at, and the
case drives it against a fixture tree in `$(scratch)`, so nothing outside `tools/loop/tests/` and the guideline moved.

## Alternatives the evidence eliminated

- **Exempt the eight ids by name.** The suite does this for `stub#owns*`, and it is why its scan needs no string state.
  It is not enough here: `stub#kept`, `stub#lost`, `stub#one` and `stub#two` are not `stub#owns*`, they live in four
  further here-documents, and a name list would have to grow with every fixture the suite writes — and an id this tool
  refuses to print is a body no move can reach.
- **Skip anything inside a here-document only**, which is the whole of the suite's scan. It removes `the#open_guard`
  and the four `stub#owns*` here-documents but not the `STUB_*_CASES='…'` strings, so `--list` still prints 8 ids twice
  and the duplicate check still refuses every move on this tree.
- **Dedupe the list before the duplicate check** (`sort -u`). The check exists to report one id answering from two
  files; silencing it would leave the pass cutting fixture text, which is the second half of the same defect.
- **Match a body by its closing brace** (`^case_…() {` … `^}`) and skip a block whose body reads like a fixture. No
  such reading exists: the four fixture bodies carry `# files:` lines exactly as real bodies do.

## Open decisions

none

The item was filed with no change and no recorded decision, and the fix follows from the scan the suite already
carries at `tools/loop/tests/loop-selftest.sh:548-560`.
