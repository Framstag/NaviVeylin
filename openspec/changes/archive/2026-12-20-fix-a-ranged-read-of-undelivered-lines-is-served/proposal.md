# Proposal: fix-a-ranged-read-of-undelivered-lines-is-served

## Why

**Root cause.** `repeatReadResult` (`tools/pi-trim-result.mjs:428`) keys the refusal on `read.path` alone and records
`entry.lines` / `entry.size` from the **raw** result (`tools/pi-trim-result.mjs:441`), while delivery was cut at
`LOOP_TOOL_RESULT_MAX_CHARS=2000`; the notice (`tools/pi-trim-result.mjs:467`) therefore names the raw file's
`lines:1-N` and refuses the very ranged read it tells the child to make (issue #1478).

**Evidence** ⊨:

- Red on the base: `repeat#aRangedReadOfUndeliveredLinesIsServed` fails with
  `a ranged read of lines the child was never handed is served: 'LINE07-abcdefgh' not found in: [LOOP-REPEAT-READ:
  … was handed over whole at turn 1 as lines:1-12 (192 characters) …]` — `tests=1 failures=1` (2026-12-20T07:56:10Z;
  `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`).
- Mutation records `1478.1`–`1478.2` drop the guard that serves an undelivered range and quote the raw file's line
  count in the notice; the case goes red for each, then green when restored (`evidence/mutation-1478.log`).
- Surface census: `tools/look.sh 'LOOP-REPEAT-READ'` → `LOOK: 29 matches in 14 files`; the rule's own engine sites are
  `tools/pi-trim-result.mjs` (4), with cases in `tools/loop/tests/cases/repeat.sh` and `adapter.sh` and the prose in
  `guidelines/Backlog.recipes.md` and `openspec/specs/agent-issue-loop/spec.md`.

surface: 29 matches in 14 files, 1 case added, 1 index arm, 2 mutation records — tools/look.sh 'LOOP-REPEAT-READ'

## What Changes

- `readRange` reads a `lines:N-M` call; `repeatReadResult` serves a ranged read of lines this child was never handed,
  without counting it or recording it, and joins the delivered lines to the entry's held ranges.
- `trimContent` records what the child actually holds after the bound cut it — the delivered line count and delivered
  size, and the delivered range — instead of the raw result's line count and size.
- The notice names what was handed over after the cut, and still points at the delivered range.
- The count bound (`LOOP_REPEAT_READ_REFUSALS`) and the broken-ledger arm are unchanged.

**Guideline route.**

LOOP-ROUTE: guidelines/Backlog.recipes.md §7a
