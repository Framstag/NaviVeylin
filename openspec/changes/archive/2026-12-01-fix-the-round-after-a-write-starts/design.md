# Design — the case that reaches the start-time refusal

## Root cause

None to fix: this item is the guard, not the defect. The mechanism it names is a **missing case**, and the one cause of
that absence is that the requirement the arm carries is asserted only by the code — no case file names the arm, its
event or its message at the run's base commit (`git grep -n "project-dirty" HEAD -- tools/loop/tests/` → no match), so
a change that removes the round's take-back (issue #1124, `tools/loop/child.sh:694`) passes the suite and the arm is
found only by the run refusing in production.

## The single fix

One case, `run#theRoundAfterAWriteStarts` in `tools/loop/tests/cases/run.sh:3413`, and its two index rows in
`tools/loop/tests/loop-case-index.sh:279` (`loop_shell_cases_moved run`'s list) and `:904` (the dispatch the case name
resolves through).

The case is the model case's shape, doubled:

- `stub_per_item_worker` (`tools/loop/tests/loop-cases.sh:563`) keys its body on `$n`, so item 1's child writes
  `stray` into `$LOOP_CHILD_ROOT/demo-owned.txt` — the caller's own tree, outside the worktree — and item 2's writes
  nothing there, and each child archives a change of its own so both items have work to close on.
- Two items are worked (`--items 2`), and the assertions are the four facts the arm decides: two `worker-prompt.md`
  starts in the child log (the chain ran to its second item), no `project-dirty` on the transcript, both items `done`
  and `closed`, and the first item's record carrying `LOOP-OUTSIDE-WRITE-RESTORED:` with `demo-owned.txt` in it — the
  path the round took back, which is what makes the second start possible.
- `git status --porcelain -- demo-owned.txt` is empty on the tree the second item was handed, so the case reads the
  tree and not only the record.

The falsification is a mutation record, `1125.1` in `tools/loop/tests/loop-mutations.sh:131`: it replaces the restore
call with a no-op and asserts this case goes red, then restores and asserts it is green again. The red is the case's
own arm — `the second item is worked too: expected 'done', got 'blocked'` — and not the recording of the write, which
the model case still owns.

## Blast radius

One case file, one declaration file, one mutation set. No production file changes: `git diff --stat` names
`tools/loop/tests/cases/run.sh`, `tools/loop/tests/loop-case-index.sh` and `tools/loop/tests/loop-mutations.sh` only.
The case costs one run of two stub items (`--minutes 90`, `--review off`), about a minute.

## Rollback

Delete the case's body, its two index rows and record `1125.1`. Nothing else reads them.

## Alternatives the evidence eliminated

- **Asserting the refusal's message instead** (what the lost `loop-cases.sh:6299` did): a message assertion is green
  while the arm can never be reached by the run, which is exactly the gap this item exists for.
- **A unit call of the arm with a dirty fixture tree**: it reaches the refusal, not the *chain* — the item's claim is
  about the second item of one run starting, and only two items in one run show it.
- **Relying on `run#childWriteOutsideTheWorktreeIsNoted`**: it works one item, so the refusal arm is never the next
  round's question and the restore's consequence is never read.
