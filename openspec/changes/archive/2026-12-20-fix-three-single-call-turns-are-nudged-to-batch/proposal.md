# Proposal — a chain of single-call turns gets a batch nudge in the request

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

**Root cause.** `tools/pi-trim-result.mjs` already registers the `context` hook over a copy of the request's messages
(`tools/pi-trim-result.mjs:773` on the base commit) and keeps the child's turn count and read tally, but the hook
returns `undefined` before doing anything unless `LOOP_TOOL_RESULT_AGE_TURNS` is non-zero
(`tools/pi-trim-result.mjs:775-776` on the base commit), and nothing in it counts the `toolCall` blocks each
assistant turn carried. The adapter reads and exports only the age key (`tools/pi-child-events.sh:122-124`), and
`tools/loop/loop.conf` records no `LOOP_BATCH_NUDGE_TURNS` key (`tools/loop/loop.conf:860` records only the age key).
So the measured 80.6 % single-call turns (56 159 of 69 676 tool-calling turns; 88 833 calls in 70 317 turns, 1.27
calls/turn — issue #1477) meet a prompt sentence (`tools/loop/prompts/worker.md:75-77`) and no mechanism.

**Evidence, verified against the tree (issue #1477).** On base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` (the base
the plan was written against):
`tools/look.sh 'LOOP_TOOL_RESULT_AGE_TURNS'` prints `LOOK: 18 matches in 9 files` (the sibling request rule's
surface), `tools/look.sh 'LOOP_BATCH_NUDGE_TURNS'` prints `LOOK: 0 matches in 0 files`, the `context` hook
(`tools/pi-trim-result.mjs:706-716` there) has no nudge call, and `tools/loop/gate.sh:866`'s `item_session_vars` names the
age key and no batch key. `tools/look.sh 'batch the lookups'` prints `LOOK: 5 matches in 3 files`, of which one is
the prompt prose at `tools/loop/prompts/worker.md:75-77` and the rest are archived evidence logs.

**The red test.** `repeat#aThirdSingleCallTurnAddsTheNudge`
(`tools/loop/tests/cases/repeat.sh`) on the base commit, production files unchanged:

```
repeat#aThirdSingleCallTurnAddsTheNudge|   three consecutive single-call turns append the batch nudge line to the request: '[LOOP-BATCH-NUDGE: 3 single-call turns — batch independent reads/greps/sed into one turn]' not found in: THREE: work\nturn\nresult\nturn\nresult\nturn\nresult
FAIL repeat#aThirdSingleCallTurnAddsTheNudge
loop-selftest: 1 of 1 cases failed
```

`evidence/red-on-HEAD.log` is the whole run verbatim and `evidence/red-on-HEAD.xml` is its tally
(`tests="1" failures="1"`, `2026-12-20T11:59:56Z`, base `3057405d2c6ff5a9f7e456bae25094f7be928d1d`).

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop's request rules beside
"A result older than the recorded age leaves the request under a line that outlives it"; the delta adds one
requirement there. The `guidelines/Backlog.recipes.md` section "What an item costs, and the bounds on it" carries the
paragraph that owns the rule, beside the bound, repeat and age paragraphs.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 1 existing adapter case extended, 4 production files edited
(`tools/pi-trim-result.mjs`, `tools/pi-child-events.sh`, `tools/loop/loop.conf`, `tools/loop/gate.sh`), 1 mutation row
added, 1 guideline paragraph added, 1 spec requirement added —
`tools/look.sh 'LOOP_TOOL_RESULT_AGE_TURNS'` printed `LOOK: 18 matches in 9 files` and
`tools/look.sh 'LOOP_BATCH_NUDGE_TURNS'` printed `LOOK: 0 matches in 0 files` before the fix; the added case name is
one row in `tools/loop/tests/cases/repeat.sh` and one dispatch arm in `tools/loop/tests/loop-case-index.sh`.

**The single fix.** The `context` hook applies a fourth request rule beside the age rule: when the project records a
positive `LOOP_BATCH_NUDGE_TURNS`, it counts trailing consecutive assistant turns that each carried exactly one
`toolCall` block and, at the recorded count, appends one `[LOOP-BATCH-NUDGE: <n> single-call turns — batch independent
reads/greps/sed into one turn]` line to the request (a new message on the returned copy, never the stored transcript)
and appends one `LOOP-BATCH-NUDGE` line to the trim record beside the child's stream. The adapter reads and exports the
key from `tools/loop/loop.conf`, which records `3`; `0` or an absent key leaves every request unchanged. No new state
metric or report column: the record lines let `tools/loop/report.sh`'s `calls/turn` column and `tools/loop-spend.py`
measure before and after.

Additive; rollback is deleting the new rule, key, export, record line, case, mutation and guideline paragraph, and
`LOOP_BATCH_NUDGE_TURNS=0` is the runtime off switch.

## Impact

- `tools/pi-trim-result.mjs` — key reader, streak/notice/record helpers, `batchNudgeMessages`, and the `context` hook
  running the age and nudge rules independently.
- `tools/pi-child-events.sh` — read `LOOP_BATCH_NUDGE_TURNS` from `tools/loop/loop.conf` with the age key's grammar
  and export it, defaulting to `0`.
- `tools/loop/loop.conf` — record `LOOP_BATCH_NUDGE_TURNS=3` with the issue #1477 measurement and off arm.
- `tools/loop/gate.sh` — add `LOOP_BATCH_NUDGE_TURNS` to `item_session_vars`.
- `guidelines/Backlog.recipes.md` section "What an item costs, and the bounds on it" — the paragraph owning the rule
  and guard case.
- `openspec/specs/agent-issue-loop/spec.md` — one added requirement via this change's delta.
- Tests — `repeat#aThirdSingleCallTurnAddsTheNudge` in `tools/loop/tests/cases/repeat.sh` with its list row and
  dispatch arm, the extended `adapter#theChildIsStartedWithTheResultBound`, and mutation `1477.1` in
  `tools/loop/tests/loop-mutations.sh`.
