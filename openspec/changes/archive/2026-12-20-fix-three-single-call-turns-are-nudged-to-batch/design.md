# Design — a chain of single-call turns gets a batch nudge in the request

## Root cause

One mechanism: `tools/pi-trim-result.mjs` already owns the `context` hook that edits a request before it is sent
(`tools/pi-trim-result.mjs:773` on the base commit), and keeps the child's turn and read tallies, but the hook returns
before doing anything unless `LOOP_TOOL_RESULT_AGE_TURNS` is non-zero (`tools/pi-trim-result.mjs:775-776` on the base
commit). Nothing in the extension counts the `toolCall` blocks each assistant turn carried, so the three single-call
turns in four that the archive measures are never answered with a batching instruction. The adapter has no
`LOOP_BATCH_NUDGE_TURNS` key to read (`tools/pi-child-events.sh:122-124` reads and exports only the age key) and
`tools/loop/loop.conf` records none (`tools/loop/loop.conf:860`), so no project records the bound and no child is
handed one.

The prompt already states the batching rule in prose (`tools/loop/prompts/worker.md:75-77`), and that prose did not
move the measured 1.27 calls per turn — the same history the repeat-read rule records.

## The single fix

Add the fourth request rule to the same `context` hook, over a copy of the messages:

- `tools/pi-trim-result.mjs` — `recordedBatchNudgeTurns(raw)` reads the recorded key with the same positive-integer
  grammar as the age key (`0`/absent off); `singleCallStreak(messages)` counts trailing consecutive assistant messages
  whose `content` carries exactly one block of type `toolCall`; `batchNudgeNotice(streak)` is the one line
  `[LOOP-BATCH-NUDGE: <n> single-call turns — batch independent reads/greps/sed into one turn]`;
  `batchNudgeMessages(messages, turns, record)` appends that line as one user message to a new array (never mutating
  `event.messages`) and appends `LOOP-BATCH-NUDGE: <n> single-call turns` once to the trim record per firing. The
  `context` hook runs the age rule when its key is positive and the nudge rule when its key is positive, instead of
  returning early on the age key alone.
- `tools/pi-child-events.sh` — reads `LOOP_BATCH_NUDGE_TURNS` from `tools/loop/loop.conf` with the same sed grammar as
  the age key and exports it, defaulting to `0`.
- `tools/loop/loop.conf` — records `LOOP_BATCH_NUDGE_TURNS=3` with the archive's measurement (80.6 % of tool-calling
  assistant turns carry one call; 14.3 % carry two; 88 833 calls in 70 317 turns, 1.27 calls/turn) and the off arm.
- `tools/loop/gate.sh` — adds `LOOP_BATCH_NUDGE_TURNS` to `item_session_vars` so a gate step does not inherit the
  gate child's nudge setting, beside the age key it already clears.
- `guidelines/Backlog.recipes.md` section "What an item costs, and the bounds on it" — one paragraph after the age
  rule's paragraph recording the nudge, its record line, the recorded key and the guard case.

## Blast radius

- `tools/pi-trim-result.mjs`: one new exported key reader, two small pure helpers and one exported rule over the
  messages copy; the `tool_result` hook, the bound, the repeat and the age rule are untouched except that the
  `context` hook no longer returns early when the age key is zero.
- `tools/pi-child-events.sh`: one env read/export beside the age key; no other export changes.
- `tools/loop/loop.conf`: one recorded key line and its comment block.
- `tools/loop/gate.sh`: one name in the `item_session_vars` array.
- `guidelines/Backlog.recipes.md` "What an item costs, and the bounds on it": one paragraph.
- Tests: one new case in `tools/loop/tests/cases/repeat.sh` with its list row and dispatch arm, one extended
  assertion block in `tools/loop/tests/cases/adapter.sh`, and one mutation in `tools/loop/tests/loop-mutations.sh`.
- The spec delta adds one requirement to `agent-issue-loop`; nothing else changes.

Rollback is deleting the new rule and key: remove `batchNudgeMessages` and its call, the `LOOP_BATCH_NUDGE_TURNS`
export/key/row/paragraph, the case and the mutation; `LOOP_BATCH_NUDGE_TURNS=0` is also the runtime off switch.

## Alternatives the evidence eliminated

- **Strengthen the prompt prose instead of a mechanism.** The rule is already prose at
  `tools/loop/prompts/worker.md:75-77` and the measured rate is still 1.27 calls/turn (issue #1477); the repeat-read
  rule had the same history before its mechanical count existed (`tools/pi-trim-result.mjs:66-68`). A prompt sentence
  is not falsifiable and would have no case.
- **Count calls in the `turn_start` hook.** `turn_start` carries no message content, and the item's premise is that
  the `context` hook is fired over a copy of the messages before each request and already keeps the turn/read tally;
  counting there reads the actual calls the last turns carried and can append the line without touching the
  transcript.
- **Append the nudge into the stored transcript or edit an earlier message.** The transcript is what an evidence check
  and the item's record read, and rewriting an earlier request message re-establishes the provider cache prefix; the
  age rule's contract is the same request-only copy, and the case checks the input array is unchanged.
- **A new state metric or report column.** The item asks for `LOOP-BATCH-NUDGE` record lines beside the stream so
  `tools/loop/report.sh`'s existing `calls/turn` column and `tools/loop-spend.py` measure the before and after; no new
  figure is named and the existing report already derives calls per turn from the event stream.
