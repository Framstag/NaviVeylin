# Design — the move as one pass

## The shape

`tools/loop/tests/split-cases.sh` takes group names (or `--all-but <group> …`) and does five things in one run, none
of which holds a line of the cases file in a shell variable:

1. **One `awk` pass** over `tools/loop/tests/loop-cases.sh` writes each selected `case_<group>_<Name>() { … }` block,
   whole, to `tools/loop/tests/cases/<group>.sh`, and every other line to a remainder file. `awk` is the only reader;
   the shell sees the ids the same pass collected, not the text.
2. **The remainder replaces the cases file**, so the moved bodies are gone from the file that held them.
3. **The moved rows leave the index's declared set** — the `  '<group>#<Name>'` lines of `LOOP_SHELL_CASES` in
   `tools/loop/tests/loop-case-index.sh`. The dispatch arms stay where they are: an arm names a function, and the
   function still exists, one file over.
4. **The new files join `LOOP_CASE_FILES`** in `tools/loop/loop.conf`, after the cases file, so the cases file's
   `loop_shell_cases` — the only one that asks the core for its cases — is still read.
5. **The assertion.** The tool compares the set of ids across every file the profile names before and after, refuses
   an id that answers from more than one file, refuses a moved id that did not land in the file it was moved to, and
   on any failure restores the three files it wrote and exits non-zero.

## Why the id set is the proof

The ids are the only thing a reader of the suite holds in common with a reader of the file: `loop_shell_cases` prints
them, the driver dispatches on them, and a moved body that lost an id or gained a duplicate is invisible to every
other check in the tree. Comparing the set before and after — not the text, which nobody can afford to read — is the
cheapest assertion the move can owe, and it is the one `driver#theCasesMoveWithoutARead` runs on a fixture of three
groups, so the assertion itself costs seconds.

## Idempotency

A group whose bodies already left the cases file is filtered out before anything is written; when nothing is left,
the tool prints `nothing to do: …` and exits 0 without touching the tree. That is what makes a re-run safe and what
the case asserts with `md5sum` over the four files.

## What was rejected

- **A shell loop that reads the file** (`while read`) — the shape that died: it holds the file.
- **`sed -i` ranges** — it would move text without any id, so nothing would say the set survived.
- **Splitting by volume** (#1129/#1130) — the axis was wrong: the failure is the reading, not the amount.

## The bound

`tools/loop/layout.tsv` carries the row for the new file (282 lines, bounded above them with the quarter the other
rows carry), so a file that grows back into something unreadable is refused by `driver#noEngineFileExceedsItsBound`.
