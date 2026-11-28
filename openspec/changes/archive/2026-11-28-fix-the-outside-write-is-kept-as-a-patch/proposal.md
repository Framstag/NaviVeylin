# A difference a round leaves in the caller's tree is kept as a patch

## Why

The reading taken around a child is turned into one transcript line and nothing else. `run_child` reads the
project's own tree before the child (`tools/loop/child.sh:283`) and after it (`:667`), and when the two readings
differ it calls `outside_write_line` (`tools/loop/child.sh:678-686`), whose body is one `printf` of the differing
status entries and the processes it can place (`tools/loop/evidence.sh:394-404`). That text reaches the child's
transcript and the note the run records; the difference itself is written nowhere. The engine's only patch writer,
`keep_leftovers` (`tools/loop/leftovers.sh:189-244`), diffs `$LOOP_WORKTREE` (`:205`) — the tree a phase *may*
write — so the caller's own tree, which a child can also write, keeps no record of what a round left in it.

Four measured instances paid the same hand-work — read the diff, decide whether it is the item's real work, re-home
it on a branch, clean the tree: #1080's `tools/loop/evidence-check.sh` (+143) and its spec hunk, 2026-11-25;
#1034's five files (+126/−3) and its archive directory, 2026-11-26 08:55 CET; `tools/__pycache__` and a probe
directory, 06:04.

- **root cause** — the moment the run knows the caller's tree moved, it has the tree in hand and writes a sentence
  about it instead of the difference; the one writer that would keep it is bound to the worktree.
- **red case** — `run#childWriteOutsideTheWorktreeIsNoted` gains six arms and fails on the tree without the call:
  `the difference a round leaves in the caller's own tree is kept as a patch of it`
  (`evidence/red-when-the-writer-is-not-called.log`, 2026-11-28).
- **requirement** — `agent-issue-loop`, "a process that writes outside its tree is caught": the run records the
  difference, so a person acts on it in minutes instead of re-deriving it from the same tree.
- **route** — `guidelines/BuildGate.md` §2a "Agent iteration protocol", the section `AGENTS.md` names as the agent
  loop's own rule set: the loop measures, and what it measures of a tree outside its worktree is kept rather than
  described.

LOOP-ROUTE: guidelines/BuildGate.md §2a

## What changes

One writer in the file that already owns patch writing — `outside_write_patch_of <phase>`
(`tools/loop/leftovers.sh`) — and one call to it at the moment the difference is recorded (`tools/loop/child.sh`):
the difference goes to `<item_dir>/outside-write/<phase>.patch`, `<phase>` being the report file the run names that
phase by, and the writer sets one global (`outside_write_patch`, declared in `leftovers.sh` and read by `child.sh` and
`evidence.sh`) so the transcript line, the item's note and the file name one another. It is a global and not a
`printf`ed path because `driver#everyPrintOnlySiteIsConverted` admits no print site that is not a redirect, a pipe or
a value hand — the shape `keep_leftovers` already takes for `$leftover_patch`.

The patch is `git -C <root> diff HEAD --no-color` plus each `git -C <root> ls-files --others --exclude-standard`
path, which is the shape `keep_leftovers` writes for the worktree; a path above 256 KiB is named in the patch rather
than copied into it. Three facts make it cheap and safe: the item's directory is already in the child's scope, the
pre-flight refuses a dirty project tree (`tools/loop/run.sh:645`) so a patch taken at a child's end applies to that
tree, and `.pi/*` is gitignored (`.gitignore:27`) so the record cannot dirty the tree it records.

Bound it does not claim: it restores nothing, grades nothing and prevents nothing. The loop still stops between runs
until the restore child lands — a patch is a record a person can act on instead of re-deriving the diff.

`surface: 1 function added, 1 global shared, 1 clause in `outside_write_line`, 1 call site, 1 layout row, 2 `shared.tsv`
rows, 6 case arms — tools/look.sh 'LOOP-OUTSIDE-WRITE'` (160 matches in 60 files: `tools/loop/evidence.sh` 6,
`tools/loop/run.sh` 3, `tools/loop/events.tsv` 2, `tools/loop/child.sh` 2, `tools/loop/worktree.sh` 1,
`tools/loop/leftovers.sh` 1, `tools/loop/tests/loop-cases.sh` 7, `tools/loop/tests/loop-mutations.sh` 1,
`openspec/specs/agent-issue-loop/spec.md` 2; the rest are archived changes).

## Open decisions

None: one writer, one call, one record.
