# Design — a ranged read of undelivered lines is served

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Root cause

`repeatReadResult` (`tools/pi-trim-result.mjs:476`) keyed its tally on `read.path` and stored `entry.lines` and
`entry.size` from the raw text before `trimContent` (`tools/pi-trim-result.mjs:628`) cut it at
`LOOP_TOOL_RESULT_MAX_CHARS`. The entry therefore claimed the whole raw file was held, so a refusal quoted the raw
line count and size and `ctx_read mode="lines:N-M"` for lines the child had never received was itself refused.

## The single fix

- `readRange` (`tools/pi-trim-result.mjs:350`) parses the `lines:N-M` mode of a read-tool call into `{from, to}`.
- An entry now carries `ranges`, the intervals of lines the child was actually handed. `trimContent` sets
  `entry.lines` and `entry.size` from the final delivered text (the trimmed content's line count and the delivered
  text's length), and records a served ranged read's delivered interval.
- `repeatReadResult` returns immediately, without counting or refusing, when a ranged read asks for a range not
  covered by `entry.ranges` (`rangesCovered`, `tools/pi-trim-result.mjs:406`); its delivered range is added by
  `addDeliveredRange` (`tools/pi-trim-result.mjs:420`). A whole read of a held path, a repeat of a held range, the
  `refuse`/`measure` arm and the count bound keep their behaviour.
- `repeatReadNotice` (`tools/pi-trim-result.mjs:444`) keeps its shape, naming the turn, the delivered range
  `lines:1-N` and the delivered size.

## Blast radius

One engine file (`tools/pi-trim-result.mjs`), one case file and its index row, two mutation records, one guideline
paragraph and one capability delta. No compiled file is touched, so no build runs for this change; the structural
checks are `node --check`, `bash -n` on the shell files, the focused case and the suite's declared-files case.

## Rollback

Revert the diff: `readRange`, `rangesCovered` and `addDeliveredRange` go, `repeatReadResult`/`trimContent` return to
keying on raw lines and size, and the new case returns to its red state on the base. No data is migrated.

## Alternatives the evidence eliminated

- **Key the refusal on `(path, range)` and store one range per entry.** Rejected because the same child reads a
  whole file cut to lines 1-6 and then a later range 7-12; an entry must remember the union of delivered intervals
  for the whole-read refusal and for a repeat of a held range to agree.
- **Leave the entry at raw lines/size and only special-case ranged reads.** Rejected because the item requires the
  notice itself to name the delivered range and size, and `repeat#aRangedReadOfUndeliveredLinesIsServed` asserts the
  notice carries `lines:1-6` and the delivered size and not `lines:1-12`.
- **Exempt all ranged reads under the count bound.** Rejected because the count bound must still bound a child that
  asks for the same held range again; only a range the child does not hold is served without counting.
