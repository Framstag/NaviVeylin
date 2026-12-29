# Proposal — a merged standing request closes its item at the boundary

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `land_clean_requests` (`tools/loop/close-arm.sh:351-422` on base
`16bb488f6f34f724dd3ac59e6e950194a166456c`) reads only the owner's *open* requests — `gh pr list` without a state
filter answers `OPEN` requests and the pass filters `.state == "OPEN"` (`tools/loop/close-arm.sh:369`,
`tools/loop/close-arm.sh:380`) — and `adopt_finished_attempt` (`tools/loop/leftovers.sh:23`) closes an item only when
it can adopt a kept **local branch** onto the base. A request the forge merged outside the run is `MERGED`, its branch
is gone from the local set, and the run's own close runs only after its own landing, so no reader closes the item the
merged request names and the finished item stays eligible as work.

**Evidence, verified against the tree (issue #1551).** The base has `land_clean_requests`
(`tools/loop/close-arm.sh:351-422`) selecting only `state == "OPEN"` and `mergeStateStatus == "CLEAN"` for the
landing, while the shipped clean-request case `leftovers#aCleanRequestIsLanded`
(`tools/loop/tests/cases/land.sh:32`, `tools/loop/tests/cases/land.sh:68`) carries an already-merged request
left as it stands. `tools/look.sh 'land_clean_requests'` prints `LOOK: 25 matches in 13 files` over this change:
the function is called at the boundary (`tools/loop/run.sh:1270`) and read one list of open requests before this
change; nothing read a `MERGED` request back against the item its branch names. The claim holds on the base commit
`16bb488f6f34f724dd3ac59e6e950194a166456c`.

**The red test.** `land#aMergedRequestClosesItsItem` (`tools/loop/tests/cases/land.sh`) on the base commit,
production files unchanged:

```
land#aMergedRequestClosesItsItem|   only the open item whose own merged request has an ancestor merge commit is closed: expected '1', got '0'
--- land#aMergedRequestClosesItsItem[0] (exit 1)
FAIL land#aMergedRequestClosesItsItem
loop-selftest: 1 of 1 cases failed
```

`evidence/red-on-HEAD.log` is the run verbatim and `evidence/red-on-HEAD.xml` its tally: XML
`tests="1" failures="1"`, run `2026-12-25T05:20:34Z`, base `55cc9b694eceb1fb6399a52f5ed6e0e78bc8ae8b`.

**Owning capability and requirement.** `agent-issue-loop`, requirement "A merged standing request closes its item at
the boundary". The routing guideline is `guidelines/Backlog.recipes.md`, the section "Refusals, records and the
landing"; its paragraph states the boundary rule this change adds.

**Surface.** 1 case added (`tools/loop/tests/cases/land.sh` and its arm in
`tools/loop/tests/loop-case-index.sh`), 1 engine file changed (`tools/loop/close-arm.sh`), 1 layout bound raised for
`tools/loop/close-arm.sh` beside the bounds for the two test files, 1 mutation row, 1 guideline paragraph, 1 shipped
spec requirement and the existing `agent-issue-loop` classification (no new `specs.json` entry) — no compiled file;
`tools/look.sh 'land_clean_requests'` prints `LOOK: 19 matches in 10 files`.
