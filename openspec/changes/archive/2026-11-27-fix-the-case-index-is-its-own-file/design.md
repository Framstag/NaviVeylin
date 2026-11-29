# Design — the case index is its own file

## Root cause

The suite's index had no file of its own. `LOOP_SHELL_CASES=(` and the dispatcher `loop_run_shell_case()` lived inside
`tools/loop/tests/loop-cases.sh`, the 26 327-line file that also holds every case body, so a case-adding change that
owed a row and an arm read the whole suite to find them — and the read it paid for was 1 798 544 bytes, of which the
two regions are 84 404.

## The single fix

Move the two regions, byte for byte, into `tools/loop/tests/loop-case-index.sh` and source that file once from the top
of the cases file. Everything else follows from the suite's existing rules and adds no new mechanism:

- `. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"` at `tools/loop/tests/loop-cases.sh:36` — the set and the dispatcher are
  defined before `loop_shell_cases()` is called, and before any caller of the file reads them.
- `tools/loop/tests/loop-case-index.sh` is named in `loop_case_core_files` (`tools/loop/tests/loop-cases.sh:52`), which
  is the existing rule for "a delta here owes the whole suite" — the index is machinery of the same kind as the cases
  file and the driver.
- One row in `tools/loop/layout.tsv:35`: `tests/loop-case-index.sh`, bound 1 482 = the file's 1 185 lines plus a quarter,
  rounded up, which is the bound rule the table's own header states. This is also the row that ends the growth the item
  names: the table now bounds a file under `tests/`, so the index cannot quietly become the file it was cut out of.
- `guidelines/Backlog.recipes.md:1230` states where the set and the arm table live, because the guideline's paragraph on
  case selection is the section a case-adding change reads first.
- `driver#theCaseIndexIsItsOwnFile` (`tools/loop/tests/loop-cases.sh:25186`) holds the move: both regions in the index
  exactly once, neither at the cases file's top level, the cases file's single source line, the set's first and last
  row, the dispatcher's first and last arm, the core-files token and the layout row.

The moved text is identical: `top_level_count` (the helper the case uses, new beside the case) skips heredoc bodies, so
the nested suites the cases file writes as fixtures are not read as this file's own arms, and a second arm table put
back at the cases file's top level is what mutation `1108.1` proves the case can see.

## Blast radius

Four files and one new one. `tools/loop/tests/loop-cases.sh` gives up the 1 174 lines of the two regions and takes 77
in their place — the comment and source line at `tools/loop/tests/loop-cases.sh:34` and the 63-line helper-and-case it
owes, net −1 097; `tools/loop/tests/loop-cases.sh:52` gains a token; `tools/loop/tests/loop-case-index.sh` is new, 1 185 lines; `tools/loop/layout.tsv` gains a row;
`guidelines/Backlog.recipes.md` gains a paragraph.

Three guards are what the move had to keep green, and they are green: the registration guard (#1107) is handed the index
file as well as the cases file, so its arm half still reads every arm; all 51 `driver#*` cases pass
(`evidence/green-driver-group.log`); and `--list` answers 589 rows where the base answers 588, the extra one being this
change's own case, immediately before the rows the core appends at run time (`evidence/list-589-cases.txt`,
`evidence/list-vs-base.diff` — the base's list taken by running the base tree's own `--list`, one added line and
nothing else).

## Rollback

One revert: delete `tools/loop/tests/loop-case-index.sh`, paste its two regions back where they were, drop the source
line, the `loop_case_core_files` token, the layout row and the guideline paragraph. The case goes red first, which is
the signal that a half-revert is not a state anyone can leave.

## Alternatives eliminated

- **Bound the 26 327-line file instead of splitting it.** The table's `layout_table_refusals` enumerates `$dir/*.sh` at
  `tools/loop/tests/loop-cases.sh:20891`, so no row for a file under `tests/` is required and #1105 owns that
  enumeration; a bound without the split leaves the read the item names exactly as it is.
- **Split the cases by group (#1103).** That is a different change with a different red case, and it does not answer
  "one file a case-adding change must read to add a row and an arm".
- **Keep a copy of the table in the cases file for the old readers.** Two spellings of one list is the drift the
  registration guard was built to catch (#929), and mutation `1108.1` is the record that the suite refuses it.
