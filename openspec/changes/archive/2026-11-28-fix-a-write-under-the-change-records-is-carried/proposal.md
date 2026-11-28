# A write under the change records is carried by the caller's-tree patch

## Why

The reading every outside-write comparison is taken from is `git -C "$LOOP_ROOT" status --porcelain -uall`
(`tools/loop/evidence.sh:252`), and `git status` names no ignored path without `--ignored`. The project's change
records are ignored — `openspec/changes/*/` (`.gitignore:82`), the directory the profile names as
`LOOP_UNTRACKED_RECORD_DIR` (`tools/loop/loop.conf:698`) — so a child that writes
`openspec/changes/<change>/<path>` in the caller's tree is invisible twice over: the comparison draws no
`LOOP-OUTSIDE-WRITE` line for it, and the patch writer #1092 added could not carry it either. `run_child` called
`outside_write_patch_of` inside `if project_state_differs` (`tools/loop/child.sh:678`), a condition that reading
never satisfies for such a write, and the writer's own walk is `git ls-files --others --exclude-standard`
(`tools/loop/leftovers.sh:266-272`), which skips ignored paths exactly as the status reading does. A round's whole
output there was recorded nowhere.

`keep_leftovers` already answered the same question for the worktree (`tools/loop/leftovers.sh:215-232`): it walks
the directory the profile names, copies each path under the 256 KiB bound, names each larger one, and names every
other ignored path in the patch's header.

- **root cause** — the one writer that could keep an ignored path runs only when a comparison that cannot see
  ignored paths reports a difference, and the walk it then takes skips them too.
- **red case** — `run#childWriteOutsideTheWorktreeIsNoted` fails on the tree without the walk:
  `the patch carries a write under the ignored change records, which no status reading could name`
  (`evidence/revert-check.log`, 2026-11-28T19:18:57Z).
- **requirement** — `agent-issue-loop`, "A difference left in the caller's tree is kept as a patch"
  (`openspec/specs/agent-issue-loop/spec.md:7051`), which this change extends to the record directory and to every
  phase, not only a phase the comparison saw move.
- **route** — `guidelines/BuildGate.md` §2a "Agent iteration protocol", the section `AGENTS.md` names as the agent
  loop's own rule set: the loop measures, and what it measures of a tree outside its worktree is kept rather than
  described.

LOOP-ROUTE: guidelines/BuildGate.md §2a

## What changes

Two files, both of them the pair #1092 wrote.

1. `tools/loop/leftovers.sh` — `outside_write_patch_of` gains the walk `keep_leftovers` already takes: each path
   `git -C "$LOOP_ROOT" ls-files --others --ignored --exclude-standard -- "$record_dir"` names is copied into the
   patch under the same 262 144-byte bound and each larger one named in a `# … not copied` line, and every other
   ignored path is named in the patch's own header at the header's bound of forty. `record_dir` is the profile's
   `LOOP_UNTRACKED_RECORD_DIR` with its trailing slash removed, taken locally as `keep_leftovers` takes it.
2. `tools/loop/child.sh` — the call moves out of `if project_state_differs`: a write the comparison cannot see is
   exactly the write whose patch that condition suppressed. The function writes nothing when the phase left nothing
   (an empty patch is removed), and the `LOOP-OUTSIDE-WRITE` line below still speaks only of a difference the
   comparison saw — carrying a path is not recording one.

Nothing else moves. The comparison keeps `LOOP_WRITE_IGNORE` (`tools/loop/lib.sh:1228`) and the requirement that an
entry no child of the run could have written is not a write
(`openspec/specs/agent-issue-loop/spec.md:485-487`): capture decides nothing, and an ignored write still neither
blocks an item nor restores anything.

## Surface

`surface: 2 engine files edited (child.sh, leftovers.sh), 1 case extended (+2 arms, the fixture's own .gitignore
gains the project's two lines), 1 mutation record added (1099.1), 0 new cases, 0 new fixtures —
tools/look.sh 'outside_write_patch_of' → 13 matches in 7 files; tools/look.sh
'childWriteOutsideTheWorktreeIsNoted' --path tools → 4 matches in 2 files`

The estimate is one walk, not a second writer: `keep_leftovers`' walk is copied, its bound and its header included,
and `layout.tsv`'s row for `leftovers.sh` keeps its bound of 528 lines over the file's 505 (no new function, no new
shared name — `outside_write_patch_of` and `record_dir` are already declared in `tools/loop/shared.tsv`).
