# Design — the run and report groups live in their own cases files

## The cause

The suite's bodies are one file. `run#` and `report#` are 199 + 53 of its 252 case bodies, interleaved with the other
groups by topic, so neither group can be read without the whole 25 344-line file, and no bound — a reader's, a
child's, a diff's — can hold a change to either. Everything the move needs already exists: the profile reads a set of
cases files (`loop-selftest.sh:507`), each file's own `loop_shell_cases` is read right after its own source (`:512`),
the two start-up readers are handed the whole set (#1122), the hunk map reads every cases file (#1123) and the rows and
arms live in the index (#1108). What is missing is the value that names the two files, the bodies in them, and a read
of one group's rows.

## The single fix

1. `loop-case-index.sh` gains two reads of the one declaration: `loop_shell_cases_moved <group>` and
   `loop_shell_cases_kept <group>`. The rows stay declared once, in index order.
2. `tools/loop/tests/cases/run.sh` and `cases/report.sh` hold the bodies, byte for byte, each with a header that names
   the group, its source and its reader, and each answering `loop_shell_cases` from the helper for its own group.
3. `loop-cases.sh` answers `loop_shell_cases_kept run report` plus the core's own list, so the kept rows stay in the
   order the index declares and the core's cases keep arriving where they did.
4. `loop.conf` names the three files in source order — the only place the set is spelled.
5. `nested_tree` writes the two cases files a nested fixture does not use and declares nothing in them, so the
   profile's set is a set of paths that exist rather than one whose absent members are skipped.
6. `driver#theMovedGroupsLiveInTheirOwnFiles` is the guard: the profile's value, each moved file's own group, the row
   counts against the index, no `<undeclared>`, and the first declared row.

## Blast radius

- `tools/loop/loop.conf` — one key's value and the comment above it.
- `tools/loop/tests/loop-case-index.sh` — two helper functions, and the header sentence that said the index is sourced
  once from the one cases file.
- `tools/loop/tests/loop-cases.sh` — `loop_shell_cases`, `nested_tree`, the restored quota-stub comment, and one new
  case body; 199 + 53 bodies leave it.
- `tools/loop/tests/cases/run.sh`, `tools/loop/tests/cases/report.sh` — new.
- `tools/loop/layout.tsv` — the index's row names the two reads in its `owns` cell, because the table is read against
  the file in both directions and a function the cell does not carry is a red case (`driver#anOwnedFunctionIsInItsOwnersFile`).
  No bound moves: the file is 1 222 lines against a bound of 1 482.
- `guidelines/Backlog.recipes.md`, the section headed "The gate and its suite" — the sentence that still said the
  suite has one cases file.

Nothing outside `tools/loop/tests/` changes behaviour: the engine runs no case.

## Rollback

Revert the profile value to `""`, move the two files' bodies back and drop the two helpers: the suite reads one file
exactly as it did. The change writes no state, no record and no profile key other than `LOOP_CASE_FILES`, so nothing
downstream has to be undone.

## Alternatives the evidence eliminated

- **Split the file by topic section.** `run#` and `report#` bodies are interleaved across every section — the first
  `report#` body stands at `loop-cases.sh:144` and the first `run#` at `:98` of the base file — so a topic split leaves
  the same 199 `run#` bodies inside the file it splits.
- **Chunk `run#` into shards now.** That is #1106's measurement (one file's size), and it needs the file this change
  creates; doing both here is two changes in one delta.
- **Let each moved file spell its own `LOOP_SHELL_CASES` copy.** A second declaration of the set is the shape #929
  refuses: a row replaced instead of inserted leaves the suite smaller and nothing red.
- **Skip a cases path the tree does not carry.** A nested fixture's tree would then read green while the profile names
  a file it never read — the silent shrinking set the registration guard exists to refuse.
