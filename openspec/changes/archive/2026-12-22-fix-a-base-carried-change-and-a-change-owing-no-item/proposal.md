# Proposal — a base-carried change is not overwritten, and a change owing no item refuses its item

- LOOP-ROUTE: guidelines/Backlog.md §6

## Why

**Root cause.** Three arms of the prepared-change path trust the tree they touch: `tools/loop/worktree.sh:257`
(`copy_named_change`) creates `$dest` and copies over it without checking whether the worktree's `HEAD` already
tracks `HEAD:$rel`; `tools/loop/lib.sh:937` (`loop_change_restore`) refuses over a live copy but names only `$target`,
so a reader cannot tell the live and archived copies apart; and `tools/loop/prescreen.sh:716` checks only that the
named change directory exists and that the readiness gate answers `ok`, so a change whose `.openspec.yaml` declares
`x-issue: none` — which `tools/check-openspec-hygiene.sh:142` accepts and line 161 skips in the duplicate loop as a
declaration that no item is owed — is handed a worker as if it answered the item.

**Evidence, verified against the tree (issue #1453).** On base `f3b951605d1ca93005d6441ff865953ac5aa82d1`, two red
cases fail: `run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree` (`the copy-in replaced a change the base already
carries`) and `changes#aChangeWithNoIssueIsAccepted` (`an item whose change owes no item leaves nothing eligible:
expected '3', got '0'`), each XML `tests="1" failures="1"` (`2026-12-22T17:45:42Z`),
`evidence/red-run-on-HEAD.log`/`.xml` and `evidence/red-changes-on-HEAD.log`/`.xml`. Transcribed from the runner's own
summary; `loop-selftest.sh` writes no JUnit XML.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns "A change the item names is
handed to its worktree" and its pre-screen refusals; `guidelines/Backlog.md` §6 "How an item becomes work" carries
the tier-B change path and gains the sentence these refusals state.

**Surface counted before the plan.**
surface: 2 cases added, 2 case-index arms added, 1 harness group added, 3 engine files edited (`worktree.sh`,
`lib.sh`, `prescreen.sh`), 5 layout bounds raised, 1 guideline paragraph, 2 spec requirements added —
`tools/look.sh 'copy_named_change|loop_change_restore'` printed 32 matches in 19 files,
`tools/look.sh 'x-issue: none' --path tools/loop` printed 5 matches in 2 files, and
`tools/look.sh 'aChangeTheBaseCarriesIsNotOverwrittenFromTheTree|aChangeWithNoIssueIsAccepted'` printed 6 matches
in 3 files.

## Impact

- `tools/loop/worktree.sh` refuses a copy-in whose destination `HEAD:$rel` already exists and names both
  `HEAD:$rel` and the working tree's source path.
- `tools/loop/lib.sh`'s restore refusal names the live copy and the archived directory it would move back.
- `tools/loop/prescreen.sh` refuses a tier-B item whose named change declares `x-issue: none` with a
  `LOOP-CHANGE-READY: refused change-unreadable=…` line and starts no child.
- Two cases are added under the `run` and `changes` harness groups, with their case-index arms and layout bounds.
- `guidelines/Backlog.md` §6 records both refusals beside the tier-B change path.
