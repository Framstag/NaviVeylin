# Fix: the child's own prompt arrives whole

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

**Observed.** `tools/loop/child.sh:366` hands a child its prompt as a path (`$child_cmd "$1"`), pi delivers that path
as the child's whole user message, and the child then reads its own prompt as a tool result — through
`LOOP_TOOL_RESULT_MAX_CHARS` (2 000, `tools/loop/loop.conf`). `trimResult` holds one class above that bound, gate and
evidence output, at `tools/pi-trim-result.mjs:284`; the path the child's prompt sits in is in no such class, so the
prompt arrives cut and every part past the first 2 000 is a turn.

**The mechanism, in one sentence.** The one file every child must read before it can work is the one file the result
bound holds no exemption for, so a 16 kB prompt is delivered as 8 reads and the run pays a turn per read.

**What the item measured.** Five children of item #1154 each read their own prompt at their first read — 16 386 B,
12 865 B, 13 524 B, 13 911 B and 14 938 B — 7 to 9 reads each before the first piece of work. Review round 1 spent 82
turns in 4 m 51 s and ended at `LOOP_CHILD_TURNS_MAX_REVIEWER=81` having written 331 B and no `LOOP-VERDICT`; its
restart made 131 tool calls in under six minutes, 112 of them `sed -n 'A,Bp'` ranges of its own prompt file, and
reached `LOOP-CONTEXT 90618` before naming a finding.

## What changes

- `tools/pi-child-events.sh` exports the path it hands the child as `LOOP_CHILD_PROMPT` — the run wrote that path, so
  it can name it.
- `tools/pi-trim-result.mjs` grows a second exempt class, `childPromptBound`: the one path `LOOP_CHILD_PROMPT` names,
  `readKey`-equal to the read the child asked for, is held to the prompt's own size instead of the ordinary bound. The
  class is bounded because the prompt is (`LOOP_WORKER_PROMPT_MAX_BYTES` = 30 000).
- The case `adapter#theBoundExemptsTheChildsPrompt` asserts the three arms: the adapter names the path, that path is
  handed over whole at the recorded bound, and a file of the same size that is *not* this child's prompt is still cut.
- `guidelines/Backlog.recipes.md`, the paragraph "What it therefore re-reads of its own work, and the one bound on it",
  names the second class beside the gate-evidence one.

## Impact

`tools/pi-trim-result.mjs`, `tools/pi-child-events.sh`, `tools/loop/tests/cases/adapter.sh`,
`tools/loop/tests/loop-case-index.sh`, `guidelines/Backlog.recipes.md`. No bound moves: `LOOP_TOOL_RESULT_MAX_CHARS`
keeps 2 000 for the ordinary result, `GATE_EVIDENCE_BOUND` keeps 4 000, and `LOOP_REVIEW_INPUT_MAX_BYTES` is untouched.
