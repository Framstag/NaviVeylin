# Design — the difference a child leaves in the caller's tree is written down

## The root cause

The reading taken around a child is turned into text and nothing else. `run_child` reads `project_state` before the
child (`tools/loop/child.sh:283`) and after it (`:667`), and when the two readings differ it calls `outside_write_line`
(`tools/loop/child.sh:678-682`), whose whole body is one `printf` of the differing status entries and the processes it
can place (`tools/loop/evidence.sh:394-401`). Its text is appended to the child's transcript and, from there, the note
the run records (`tools/loop/run.sh:1356`, `:1376`) — and nothing writes the difference itself anywhere. The only patch
writer in the engine, `keep_leftovers` (`tools/loop/leftovers.sh:189-244`), diffs `$LOOP_WORKTREE` (`:205`), which is
the tree a phase *may* write, so the tree it *did* write has no record of the work left in it. Four measured instances
paid the same hand-work — read the diff, decide whether it is the item's real work, re-home it on a branch, clean the
tree: #1080's `tools/loop/evidence-check.sh` (+143) and its spec hunk, 2026-11-25; #1034's five files (+126/−3) and its
archive directory, 2026-11-26 08:55 CET; `tools/__pycache__` and a probe directory, 06:04.

## The fix

One writer in the file that already owns patch writing — `outside_write_patch_of <phase>`
(`tools/loop/leftovers.sh`) — and one call to it where the difference is recorded (`tools/loop/child.sh`):

```
outside_write_patch_of "$phase"
outside_write_line "$before" "$after" >> "$2"
…
[ -z "${outside_write_patch:-}" ] ||
  outside_write_note="$outside_write_note; the difference is kept in $outside_write_patch"
```

The writer sets one global, `outside_write_patch`, declared at the head of `leftovers.sh` and named in `shared.tsv`
with `child.sh` and `evidence.sh` as its readers — the same shape `keep_leftovers` uses for `leftover_patch` in
`run.sh`. It does not return the path on stdout: `driver#everyPrintOnlySiteIsConverted` admits no print site that is
not a redirect, a pipe or a value hand (`>> file`, `| cmd`, `$(…)`), so a function whose whole output is a path is a
red case in this engine, and the global is the form the file's own patch writer already takes.

The writer takes the shape `keep_leftovers` already uses for the worktree: `git -C <root> diff HEAD --no-color` for the
tracked half, then each `git -C <root> ls-files --others --exclude-standard` path as a `diff -u --label /dev/null
--label b/<path>` hunk; a path above 262 144 bytes is named in a comment rather than copied, as the kept worktree's
patch names it. Three facts make it cheap and safe:

- `item_dir` is already in the child's scope — `child.sh` is sourced by `run.sh` (`tools/loop/run.sh:42-43`), which sets
  it per item (`:1169`) — so the record lands in the item's own directory beside the report it names.
- the pre-flight refuses a dirty project tree (`tools/loop/run.sh:645`), so a patch taken at a child's end applies to the
  tree it was taken against; that is the arm `git apply --check` in the case asserts.
- `.pi/*` is gitignored (`.gitignore:27`), so the file cannot dirty the tree it records — a writer that changed the
  status it was recording would re-trigger its own reading.

The file is named after the phase's **report** (`$2`), not the prompt `$1`: every round of a role is handed a prompt of
the same name (`worker-prompt.md`, `review-prompt.md`), so a prompt-named patch would overwrite the record of an earlier
round, while the report is the one file the run names a phase by (`worker-report.md`, `review-report-1.md`).

`outside_write_line` keeps the signature and the sentence it had and gains one clause: when `outside_write_patch` is
non-empty it appends `; the difference is kept in <path>`, so the transcript line, the item's note and the file name
one another. A round whose difference left nothing to keep sets the global empty and the line reads exactly as it did.

## Blast radius

`tools/loop/leftovers.sh` (one function and the global it sets), `tools/loop/child.sh` (the `if project_state_differs`
block), `tools/loop/evidence.sh` (`outside_write_line`'s one new clause), `tools/loop/layout.tsv` (the new function in
its owner's row), `tools/loop/shared.tsv` (two rows, the function and the global) and `tools/loop/tests/loop-cases.sh`
(six arms in the existing case). No reader of the
transcript, the state file or the report vocabulary changes: the requirement this satisfies (`agent-issue-loop`, "a
process that writes outside its tree is caught") keeps every sentence it had, and gains the record.

The owning guideline section is `guidelines/BuildGate.md` §2a "Agent iteration protocol" — the section `AGENTS.md`
naming the agent loop's own rule set. It owes no edit here: it states what a session does with what it measures, and
this change adds the record a session's caller keeps, not a rule a session follows. The rule this diff owes its edit
to is the spec delta below, which is where the engine's contract for the outside-write reading lives.

## Rollback

Revert the commit: the call at `tools/loop/child.sh:679` returns to the three lines it made before, the writer in
`leftovers.sh` becomes dead code, and the layout row, the two `shared.tsv` rows and the case's arms go with them.
Nothing reads the patch, so
no state written while it existed needs repair.

## Alternatives eliminated

- **Reusing `keep_leftovers` with a root argument.** It is bound to `$LOOP_WORKTREE`, its `record_dir` clause, its
  `$leftover_patch` global and the item's patch path; a second caller through it would have to parameterise four things
  the worktree's own record has no use for, and a mistake there costs the kept worktree's record, which is a repair the
  loop cannot make. A separate writer shares the shape and none of the state.
- **Capturing the diff in the heartbeat instead.** The heartbeat reads the tree twenty times a second to attribute a
  writer, not to record work; a patch per reading would be hundreds of files and would record a tree mid-write.
- **Recording the ignored paths too** (the `record_dir` clause `keep_leftovers` adds). Out of scope and it would put
  build output in the patch; the item that owns the restore and the ignored-path scope is separate from this one.
