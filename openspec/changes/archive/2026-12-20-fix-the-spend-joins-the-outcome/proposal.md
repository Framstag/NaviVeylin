# Proposal — loop-spend reads each item's outcome beside its spend

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

**Root cause.** `tools/loop-spend.py:273` `read_items()` walks `.pi/issue-loop/items/*` and aggregates prompt,
cache-read and output tokens per item; it never reads the run's own state records (`runs/*.json` and `run.json`
beside the item directory), so an item's spend cannot be joined to how the run recorded it ended and every claim
about a spend lever stays a token claim.

**Evidence, verified against the tree (issue #1078).** The red case `spend#theOutcomeJoinsTheFreshShare` fails on
base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with the join absent — no `LOOP-SPEND-OUTCOME` row is printed and
`--json` has no `byOutcome` (`KeyError: 'byOutcome'`) — XML tests=1 failures=1 (`2026-12-20T05:22:59Z`),
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. Its two sibling cases
`spend#anItemsAttemptsAreItsRunRecords` and `spend#theLatestRunRecordAnswersTheItem` fail on the same base with
the same absence.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop's measurement
tooling; `guidelines/Backlog.recipes.md` section 7b "What an item costs, and the bounds on it" carries the
paragraph this change adds.

**Surface counted before the plan.**
surface: 3 cases added, 0 rewritten, 1 production file edited (`tools/loop-spend.py`), 1 selftest file edited
(`tools/loop/tests/loop-spend-selftest.sh`), 3 documentation files touched (`guidelines/Backlog.recipes.md` section 7b,
`guidelines/Build.md`, `.pi/skills/loop-spend/SKILL.md`), 1 study added
(`docs/2026-12-20-fresh-share-quality-analysis.md`) — `tools/look.sh 'LOOP-SPEND-OUTCOME' --files` (1 file before
the change), `tools/look.sh 'read_items' --files` (2 files: `tools/loop-spend.py` and one archived evidence
script).

## What changes

`tools/loop-spend.py` reads `runs/*.json` and the live `run.json` beside the item directory (`read_outcomes`) and
joins each item's `result`, `verdict` and `attempts` onto its row; `perItem` and `--json`'s `byOutcome` carry the
join, and the report prints one `LOOP-SPEND-OUTCOME` line and one `Per outcome` table row per result. An item no
record names is charged to `unknown` with `0` attempts rather than dropped. The study
`docs/2026-12-20-fresh-share-quality-analysis.md` reads the archive's ~304 items through the join and finds the
fresh-share coefficient against `done` is null (r = −0.002), so the epic's arm experiment has nothing to find on
this covariate.

## Impact

- `tools/loop-spend.py`, `tools/loop/tests/loop-spend-selftest.sh`
- `guidelines/Backlog.recipes.md` section 7b, `guidelines/Build.md`, `.pi/skills/loop-spend/SKILL.md`
- `docs/2026-12-20-fresh-share-quality-analysis.md` (new)
- `openspec/specs/agent-issue-loop/spec.md` (one requirement added by this change)
