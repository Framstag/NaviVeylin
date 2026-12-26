# The pre-screen reads the tracker once, instead of once per candidate

## Why

The pre-screen decides each candidate from fields no cheaper read carries: the body (the tier shape, the change
claim, the citations), the labels, the tracker's own `issueType` and `parent`, and the blocking edge. So it asked
the tracker for one candidate at a time — `tools/loop/prescreen.sh` calls `loop_issue_json`
(`tools/loop/lib.sh`), which is one `gh issue view <n> --json …` — and a comment read beside it asked again for the
candidates that were parked or refused.

Measured 2026-12-07, three runs in a row: the gap between `=== night run starts ===` and the first `round:` line was
**three and a half minutes**, with one `gh issue view` after another visible in `ps`, over a tracker of 65 open
items — the same half hour on each of that night's nine rounds and on every reboot-resume. The 2026-12-08 loop
attempt measured the fix but never landed it, and left the item `status/on-hold` behind one unexplained
`absentCitation` difference in its A/B (answered 2026-12-26, below).

**Root cause.** `tools/loop/prescreen.sh`'s candidate loop reads each item with `loop_issue_json`
(`tools/loop/lib.sh`), one `gh issue view` per candidate per round. The fix is one read of the whole backlog, and the
red case is `prescreen#theSnapshotAnswersWhatTheTrackerWould`: without the snapshot the stub `gh` records more
`gh issue view` calls than with it, over one and the same fixture. The requirement the defect contradicts is
`agent-issue-loop`, "The pre-screen reads the tracker once per run" (added by this change).

**The blocker, answered.** The 2026-12-08 A/B differed on `absentCitation` in one row. It is the citation index's
untracked-file term (`tools/issues/lib.sh` builds it with `git ls-files --cached --others --exclude-standard`) and
not this change: all 211 open items answer a byte-identical `title` and `body` from `gh issue list` as from
`gh issue view`, and one token flips class on an untracked file alone (`sheet.md` is `suffix` with
`tools/scratch/sheet.md` present and `absent` in an index of tracked paths only). That score is a defect of its own
and is filed separately (#1740); it is not fixed here.

## What changes

One read of the backlog — `gh issue list --limit 500 --json
number,title,body,labels,issueType,parent,blockedBy,author,state`, the CLI's own default state, one file per issue —
answers every field a candidate decision reads, and a read that asks for none of the comments is answered from it.
Nothing else moves: a comment read, an issue the snapshot does not hold and a run without one go to the tracker
exactly as before, and a snapshot that cannot be built is not an error — every read falls back to the per-item call,
so the failure direction is the behaviour of today rather than a screen that decides a candidate from nothing.

Measured 2026-12-26 on the live tracker, one tree, both engines, back to back (`--dry-run --json`): 344 s on the
per-candidate path, **148 s** with the snapshot, and the two queues **byte-identical** (100 967 bytes, 111 eligible).
No verdict, label, rank or refusal changes — that equivalence is the acceptance criterion, not the speed.

The state is deliberately not named: the CLI's default for `gh issue list` is the open set, which is what a
candidate is, and writing the word for it would put a status value in the engine —
`tools/check-portability.sh` refuses exactly that.

## Impact

- `tools/loop/lib.sh` — `loop_issues_snapshot`, and the snapshot arm in `loop_issue_json`.
- `tools/loop/prescreen.sh` — the one read per round.
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv` — the raised bounds and the declaration the engine's own checks
  read.
- `tools/loop/tests/cases/prescreen.sh`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/cases/run-1.sh` —
  the acceptance case, its arm, and the three cases whose scenario the snapshot supersedes.
- `tools/issues/tests/fixtures/gh` — `issue list` projects the fields named after `--json` as `issue view` does, and
  `GH_STUB_CALL_LOG` records the calls the stub serves.
- `guidelines/Backlog.recipes.md` §7b — what the pre-screen's own start costs.

Additive: no requirement is removed and no writer's contract changes; the rollback is the per-item read, which is
still the fallback and every run's behaviour before this change.

## Evidence

- Red case: `prescreen#theSnapshotAnswersWhatTheTrackerWould` — one `issue list` covers the backlog and the
  per-candidate reads fall, while the two queues stay byte-identical.
- Mutation pair: `del(.labels)` on the snapshot's document (identity clause red), and a snapshot never served (the
  read saving red); both restored and green again.
- Superseded scenarios established rather than removed: `prescreen#oneUnreadableCandidateDoesNotStopTheScreen`,
  `prescreen#anUnansweredTrackerIsNotAnEmptyQueue` and `run#aFailedPreScreenRecordsItsStopReason` refuse the snapshot
  read first, because an item a snapshot carries cannot be unreadable on its own.
- Owning requirement: `agent-issue-loop`, "The pre-screen reads the tracker once per run".
- Guideline section: `Backlog.recipes.md` §7b — what an item costs, and the bounds on it.

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Out of scope

- The checkouts, not the commits: making `absentCitation` a function of the commit is #1740.
- `tools/loop/worktree-arm.sh`'s read of the one picked item, with its comments. That is one read per run.
- `tools/issues/list.sh --json` keeps answering without bodies: the selection path is deliberately cheap.
