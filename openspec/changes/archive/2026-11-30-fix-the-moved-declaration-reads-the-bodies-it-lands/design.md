# Design — the declared rows are read from the file that received the bodies

## Root cause

`tools/loop/tests/split-cases.sh` writes a group file's declared set from the pass's own row log: the `awk` pass at
`:217-232` of the base `f5ab5137` — every `:NNN` in this section is a line of that tree, which this change moves —
appends `<group>#<Name>` to `$tmp/rows` at `:226` and prints the declaration block from that log at `:245`,
in the same loop that appends the bodies it wrote at `:229`. The log is the pass's *expectation* of what it moved; the
file is what moved. They part company wherever the pass stops seeing a body's end — its end rule is the line `}`
(`:230`), so a body that closes on a shorter line leaves the pass inside that body and the lines that follow, another
group's bodies among them, are written into the same file. Nothing between `:234` and `:308` reads a `loop_shell_cases`
block, so the declaration stays short, the assertion passes (it compares `^case_` scans, `:276-301`), and the tool
exits 0 over a file whose bodies the suite cannot select.

## The single fix

Three reads replace one:

1. **Generation** (`:240-258`): the rows for group `<g>` are `ids_of` over the group file the pass just wrote, filtered
   to `^<g>#`, in file order — the same scan the rest of the tool shares (`:104-113`) — and the declaration block is
   printed from that reading at `:252`. The row log disappears with the `-v rows` the pass no longer needs.
2. **The index's drop** (`:260-268`): the lines removed from `LOOP_SHELL_CASES` are the rows that same reading names, so
   a body that landed is dropped from the index even when the pass's own end rule missed it.
3. **The assertion** (`:283-341`): a new reader `declared_of` (`:289-297`) takes a cases file and prints the rows its
   own `loop_shell_cases` block carries — the literal `printf '%s\n' '<group>#<Name>'` lines between
   `loop_shell_cases() {` and its closing `}`. For every group file this run wrote (`:326-341`), the set of those rows
   must equal the set of `^case_` ids the file holds, or the run restores the four files it wrote and exits 1 naming the
   file, the rows it declares and the ids it holds.

`declared_of` reads the block's text instead of sourcing the file. Sourcing is what the suite does
(`tools/loop/tests/loop-selftest.sh:504-517`) and is the fuller reading, but a cases file's declaration may delegate to
the index (`loop_shell_cases_moved <group>`, `cases/run.sh:15-17`) or ask the core for its own case list
(`loop-cases.sh:38-46`, which compiles the core), so a tool run would pay a compile to answer a question about text it
just wrote. The bound is stated in the requirement: the file the tool wrote carries a literal list, and that list is
what is read back.

## Blast radius

One engine script (`tools/loop/tests/split-cases.sh`, ~30 lines changed), one case body
(`driver#theCasesMoveWithoutARead`, `tools/loop/tests/loop-cases.sh:14033`), one guideline section
(`guidelines/Backlog.recipes.md`, the section "The gate and its suite") and the capability delta. The suite's own reading of the declaration
(`loop-selftest.sh:504-517`), the index file's shape and `LOOP_CASE_FILES` are untouched; `--list`, `--case-files`,
`--dry-run` and the `nothing to do` path are unchanged, so a tree already split reads the same.

## Alternatives the evidence eliminated

- **Source each file and compare what `loop_shell_cases` answers.** The faithful reading, and the one the suite takes —
  eliminated because the real cases file's declaration calls `loop_core --cases` (`loop-cases.sh:45`), so the tool would
  compile the core to check a text it just wrote, on every run, inside the gate.
- **Keep the row log and assert it against the file.** It would catch the divergence and leave the wrong source in
  place: the declaration would still be written from the log, so the tool would refuse moves it could have made
  correctly, and the two readings would have to be kept in step by hand.
- **Assert over the whole tree's declared set** (every file the profile names, each one's declaration read back).
  Eliminated by the same compile above plus the delegating declarations: the files this run does not write answer
  through the index, whose rows the drop already moves, and the existing duplicate check (`:284-289`) is what holds
  them apart.

## Rollback

Revert the script and the case body; the change writes no data and no state, and a tree the tool already split is
readable by both versions (`--list` and `--case-files` are untouched). No migration.
