# Proposal — the restore names only what it put back

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

`restore_project_difference` (`tools/loop/leftovers.sh:517`) puts a tracked path back with
`git -C "$LOOP_ROOT" checkout -- "$p" >/dev/null 2>&1` (`:548`) and **drops the exit status**, then appends the path
to `restored` whether or not the checkout wrote anything (`:553`), so the `LOOP-OUTSIDE-WRITE-RESTORED:` line
(`:567`) names a path the round never put back.

The condition holds in the tree today. `./tools/look.sh 'OUTSIDE-WRITE-RESTORED|outside-write-restored'` names the
printer (`tools/loop/leftovers.sh:567`) and the case that pins its text
(`tools/loop/tests/cases/run-3.sh:831`, expected line
`LOOP-OUTSIDE-WRITE-RESTORED: caller/demo-theirs.txt demo-owned.txt openspec/changes/demo/x.md`), and
`caller/demo-theirs.txt` is exactly the path the fixture made unrestorable by making its own directory read-only
(`run-3.sh:736-745`). The same case asserts that path twice more as *not* put back: `LOOP-OUTSIDE-WRITE-KEPT:  D
caller/demo-theirs.txt` (`run-3.sh:819`) and, from the round that follows, `LOOP-OUTSIDE-WRITE-NOT-OURS:
caller/demo-theirs.txt` (`run-3.sh:824`). One line says it was put back while the two beside it say it was not.

Root cause: the restore's own success is never read, so the `RESTORED` arm's membership test is "was this path in the
difference" rather than "did the checkout put it back" — and the case added with #1124 pins the overstatement, so
correcting the printer alone reddens the suite for the right reason and the pair teaches the next reader to leave both
alone.

Owning requirement: `agent-issue-loop`, "The restore names what it could not take back"
(`openspec/specs/agent-issue-loop/spec.md:7372`), which already SHALLs the line to name "the paths its checkout put
back". The printer, not the requirement, is what disagrees; the delta states the per-path condition the requirement
implies and puts the case on it, so a later edit to the arm has a sentence to read as well as a string.

Red test: `run#childWriteOutsideTheWorktreeIsNoted` with this change's assertion
(`LOOP-OUTSIDE-WRITE-RESTORED: demo-owned.txt openspec/changes/demo/x.md`) and production untouched fails on HEAD —
`FAIL run#childWriteOutsideTheWorktreeIsNoted`, `loop-selftest: 1 of 1 cases failed` (its own tests=1 failures=1, not retained:
the fixture transcript's report line, which has no JUnit XML), 2026-12-02,
`evidence/red-on-base.log`:

```
LOOP-OUTSIDE-WRITE-KEPT:  D caller/demo-theirs.txt
LOOP-OUTSIDE-WRITE-RESTORED: caller/demo-theirs.txt demo-owned.txt openspec/changes/demo/x.md
FAIL run#childWriteOutsideTheWorktreeIsNoted
loop-selftest: 1 of 1 cases failed
```

Owning guideline section: `guidelines/Backlog.recipes.md`, "Running one item: the script, the child and the
package", the paragraph that describes taking the difference back (`:319-327`). It names the two paths left standing
and the remainder read afterwards, and it does not say the `RESTORED` line is the checkout's own verdict — the sentence
this change adds there is one line, in that paragraph.

## What Changes

1. `tools/loop/leftovers.sh:547-553` — the tracked arm's `restored=` append moves inside a `if git … checkout …; then`,
   so a checkout that exits non-zero contributes no path to `restored`; the untracked arm appends only when its own
   removal left nothing behind (`if [ ! -e "$LOOP_ROOT/$p" ]`). Nothing else moves: the path list, the index test, the
   `KEPT` reading and the function's exit status are #1098's.
2. `tools/loop/tests/cases/run-3.sh` — the `RESTORED` assertion expects the two paths the round really put back, and a
   new `assert_not_contains` reads the caller's unrestorable path out of that line, so the arm is asserted as a claim
   about the checkout rather than a claim about the difference.
3. `tools/loop/tests/loop-mutations.sh` — record `1142.1` drops the status check, so the case reddens on the arm it
   now owns.
4. The guideline's take-the-difference-back paragraph (`guidelines/Backlog.recipes.md`) — one sentence: the `RESTORED`
   line carries only the paths the restore put back,
   and a path it could not is named by the `KEPT` reading alone.
5. `tools/loop/layout.tsv` — `leftovers.sh`'s bound raised with the growth stated beside it.

Surface, counted before the plan: `./tools/look.sh 'OUTSIDE-WRITE-RESTORED|outside-write-restored' --files` names, in
the live tree, `tools/loop/leftovers.sh` (2 matches), `tools/loop/tests/cases/run-3.sh` (3) and
`tools/loop/tests/loop-mutations.sh` (1); `openspec/specs/agent-issue-loop/spec.md` (5) carries the requirement text.
So: 1 case rewritten, 0 cases added, 0 fixtures realigned, 1 mutation record added, 1 engine file, 1 guideline
paragraph, 1 table row — 5 files besides this change.

## Impact

- Capability: `agent-issue-loop` — one MODIFIED requirement, its one scenario extended, its case unchanged in name.
- Gate: `tools/loop/**` is the loop's own suite, `tools/loop/tests/loop-selftest.sh`, plus the mutation harness
  `tools/loop/tests/loop-mutations.sh --check`.
- No prompt, no profile value, no path that is *attempted* for restore, and no KEPT or patch arm changes.
