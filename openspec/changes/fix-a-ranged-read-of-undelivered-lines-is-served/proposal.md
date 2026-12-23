# Proposal — a ranged read of undelivered lines is served

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Root cause.** `tools/pi-trim-result.mjs:476` (`repeatReadResult`) keyed the repeat-read refusal on `read.path`
alone and recorded `entry.lines` / `entry.size` from the raw tool result before `LOOP_TOOL_RESULT_MAX_CHARS` cut it
(`tools/pi-trim-result.mjs:628`, `trimContent`). A whole read of a 12-line file cut at 96 characters therefore
entered the tally as lines 1-12 and 192 characters, and a ranged `ctx_read mode="lines:7-12"` of lines the child
never held was refused with a pointer back to `lines:1-12` (issue #1478). Over the archive the same rule refused
4 629 reads, 3 002 (64.9 %) of them ranged reads joined to a `lines:` mode — `evidence/repeat-read-census.log`.

**Evidence, verified against the tree (issue #1478).** The red case
`repeat#aRangedReadOfUndeliveredLinesIsServed` fails on the base with the guard absent:
`a ranged read of lines the child was never handed is served: 'LINE07-abcdefgh' not found in: [LOOP-REPEAT-READ:
… lines:1-12 (192 characters) …]` — XML `tests="1" failures="1"` (`2026-12-18T23:23:47Z`),
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. After the change the same case passes — XML
`tests="1" failures="0"` (`2026-12-18T23:30:58Z`), `evidence/after-change.log` and `evidence/after-change.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the repeat-read rule
("A second read of a path a child was handed is counted, and the arm decides its answer");
`guidelines/Backlog.recipes.md` section 7a "Running one item: the script, the child and the package" carries the
paragraph this change updates.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 2 engine helpers and 3 edits in 1 engine file (`pi-trim-result.mjs`),
1 guideline section updated, 2 mutation records added, 1 spec delta —
`tools/look.sh 'repeatReadResult|repeatReadNotice|LOOP-REPEAT-READ|aRangedReadOfUndeliveredLinesIsServed' --path tools`
(29 matches in 6 files).

**The single fix.** `repeatReadResult` records the delivered lines and size after the bound cut them, serves a
`mode="lines:N-M"` read whose range the child does not hold, and adds its delivered range to the entry; a refusal
then names the delivered range and size and points at that range (`evidence/after-change.log`). Whole reads of a
held path, the count bound and the broken-ledger arm are unchanged; the mutations `1478.1` and `1478.2` prove the
new case notices both halves (`evidence/mutation-1478.log`).

## What Changes

- **`tools/pi-trim-result.mjs`** — `readRange` parses `mode="lines:N-M"`; `repeatReadResult` keeps the interval
  of lines the child actually holds, serves a ranged read outside what is held, and refusal notices quote the
  delivered range and size; `trimContent` records the trimmed text's lines and size on the entry.
- **`tools/loop/tests/cases/repeat.sh` and `tools/loop/tests/loop-case-index.sh`** — the new case
  `repeat#aRangedReadOfUndeliveredLinesIsServed`, its declared row and its dispatch arm.
- **`tools/loop/tests/loop-mutations.sh`** — records `1478.1` and `1478.2`, both red on the new case.
- **`guidelines/Backlog.recipes.md`** section 7a — the repeat notice names the delivered range and size, and a
  ranged read of lines the child does not hold is served.
- **`openspec/specs/agent-issue-loop/spec.md`** — the modified requirement and its new scenario.
