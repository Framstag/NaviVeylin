# Proposal — an unreadable tracker is no refusal in the streak

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `tools/loop/core/Budget.java:183-197` (`Budget.decide`) builds the refusal streak from
`result == "blocked"` records whose `stopReason` is not `"bound"` and never reads the record's `verdict`, so a
block recorded `blocked` with `verdict: unreadable` (`tools/loop/worktree-arm.sh:84`) sits in the streak exactly as
a refusal about the tree does. The item's cited line in `tools/loop/state.sh` is no longer where the decision is taken:
the arithmetic moved to the Java core by #908, and the shell entry point `tools/loop/state-queue.sh:100-119`
delegates to `loop_core budget`; the defect is unchanged in the core.

**Evidence, verified against the tree (issue #982).** On base
`220f852b7f8ea8d55a06ba5c840f15f0edeb7872` the red case `state#anUnreadableTrackerIsNoRefusal` fails with the guard
absent: `two unreadable blocks do not stop the run: expected '0', got '3'` — XML `tests="1" failures="1"`
(`2026-12-20T03:28:55Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. On that base the streak counts
every `blocked` record without a `bound` stop reason, including the three `verdict: unreadable`, 0 s, 0 token
records `#918`, `#943` and `#945` of the run `2026-11-20T09:58:14Z → 17:19:36Z` that stopped after 441 of its 720
minutes with 86 item slots and 279 minutes unspent. `tools/loop/worktree-arm.sh:76-78` and
`guidelines/Backlog.recipes.md:1534-1544` state the old rule — that such a record is a refusal and a tracker that
answers nothing still ends the run on the streak — which is what this narrows against the record that started no
child and reached no gate, provider or tree.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop's record of an item the
tracker does not answer for; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries
the paragraph this change updates.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 1 mutation row added, 1 engine file edited (`Budget.java`), 1 comment
edited (`state-queue.sh`), 3 layout rows realigned (`tools/loop/layout.tsv`), 1 guideline paragraph and 1 spec
requirement with 2 scenarios —
`./tools/look.sh 'consecutive refusals|LOOP_REFUSAL_STREAK_STOP'` prints
`LOOK: 40 matches in 22 files`.

## Impact

- `tools/loop/core/Budget.java` — the streak ignores a record whose verdict is `unreadable`.
- `tools/loop/state-queue.sh` — the comment beside `cmd_next_head` names the verdict clause.
- `tools/loop/layout.tsv` — the three raised bounds for the edited scripts.
- `guidelines/Backlog.recipes.md` section 7d — the paragraph on an unanswerable tracker updated.
- `openspec/specs/agent-issue-loop/spec.md` — the requirement and two scenarios updated through this change.
- `tools/loop/tests/cases/state.sh`, `tools/loop/tests/loop-case-index.sh`,
  `tools/loop/tests/loop-mutations.sh` — the red case, its dispatch arm and mutation 982.1.

Additive within the existing record vocabulary; no state schema change. A run whose tracker answers nothing now
walks its queue at one failed read per item and ends on `queue empty`. Rollback is a revert of the diff: no data
migration and the `Budget.java` hunk is one disjunct.
