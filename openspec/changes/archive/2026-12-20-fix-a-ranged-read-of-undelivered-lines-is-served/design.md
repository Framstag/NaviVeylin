# Design: fix-a-ranged-read-of-undelivered-lines-is-served

## Root cause

`repeatReadResult` (`tools/pi-trim-result.mjs:428`) keys the repeat-read refusal on `read.path` alone, and stores
`entry.lines = resultLines(text)` and `entry.size = text.length` (`tools/pi-trim-result.mjs:441`) from the raw tool
result before `trimResult` cuts the delivery at `LOOP_TOOL_RESULT_MAX_CHARS`. A child that holds only the first cut
lines is refused on a ranged read of lines beyond them, and the notice (`tools/pi-trim-result.mjs:467`) cites the raw
file's `lines:1-N` and size and sends it to read the raw range it does not hold.

## The single fix

- `readRange(tool, input)` reads the `lines:N-M` range a read call names, or `null` for a whole-file call.
- `rangesCovered` tests whether every delivered line of the requested range is already in the entry's held ranges;
  `addDeliveredRange` merges delivered ranges into the entry.
- `repeatReadResult` serves a ranged read of lines the child was never handed (`ranged && entry.handed &&
  !rangesCovered(...)`) with the text, without a count or a record; a whole read of a held path is still refused.
- `trimContent` stores what the child actually holds: `deliveredContentLines` (the content before the trim notice's
  marker), the delivered size, and the delivered range(s), so the notice cites the delivered range and size.
- `repeatReadNotice` says "was handed over at turn" rather than "handed over whole", because the delivery may have
  been cut.

## Blast radius

One engine file (`tools/pi-trim-result.mjs`); its cases (`tools/loop/tests/cases/repeat.sh`, dispatch in
`tools/loop/tests/loop-case-index.sh`), mutation records (`tools/loop/tests/loop-mutations.sh`), layout bounds
(`tools/loop/layout.tsv`), the owning guideline section (`guidelines/Backlog.recipes.md`, route in `proposal.md`) and the shipped
requirement (`openspec/specs/agent-issue-loop/spec.md`). No other capability is touched; the count bound and the
broken-ledger arm are unchanged.

## Rollback

Revert the change's single commit: the engine file returns to keying the refusal on the path and storing the raw
line count/size, the case and its bound rows are removed with it, and the guideline and shipped requirement revert
with the delta.

## Alternatives eliminated

- **Key the refusal on the requested range as a second key** (path+range): it would still refuse a ranged read whose
  lines the child never received, which is the symptom, and would duplicate a whole-file entry per range.
- **Never refuse a ranged read**: it would silence the count bound's refusal for ranges the child does hold, changing
  an invariant the item says stays.
- **Change only the notice wording**: it would name the delivered range while still refusing the ranged read the
  notice points at; the red case asserts the served lines.
