# Fix: the report says which of its closures the run adopted

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why

**Observed.** The three count sites and the row print a closure as a closure. `tools/loop/state.sh:357` (the live
`show`) and `tools/loop/state.sh:1653` (the run report) count `select(.result == "done")` and print `closed N`;
`tools/loop/report.sh:147` derives the same figure and prints it at `tools/loop/report.sh:286`, `:289` and `:293`;
and the row template `tools/loop/state.sh:1722` prints `\(.result)` — the word `done` — in its outcome column. An
adoption, whose fact the sibling change records as `adopted: true` (`openspec/changes/archive/2026-11-27-fix-an-adopted-closure-says-so`),
therefore reaches the reader as an authored closure with no tokens.

**Evidence.** `.pi/issue-loop/runs/2026-11-20T09:58:14Z.json` reports `closed 4`, and two of the four (`#978`,
`#900`) are adoptions whose rows print `done` with `-` where wall, tools and tokens would be. Read over 4 closures
that is 44.8 Mtok a closure; over the 2 closures the run authored it is 89.5 Mtok (`#950` 29.5 M, `#964` 21.0 M) —
measured 2026-11-23, and the population of affected rows was 5 then and 7 on 2026-11-24.

**Fix.** The readers say it: `closed N · of which adopted M` at `tools/loop/state.sh:357`, `tools/loop/state.sh:1653`
and the three endings of `tools/loop/report.sh` (`:286`, `:289`, `:293`), and the row's outcome column reads
`adopted` where the item is one (`tools/loop/state.sh:1722`). `M` is read from the recorded field
(`tools/loop/report.sh:152` is the one derivation) and never inferred from the spend: a `merged` object beside no
`metrics.tokens` is equally true of an authored closure under a provider that streams no usage — which is the
provider `report#zeroUsagePrintsDashNotZero` exists for — so the dash keeps meaning *not measured* and never *nothing
was spent*.

**Appended, never reordered.** The new phrase joins the yield line after `cut N`, so no column index a case reads
moves: the 5 cases that assert the `closed … · mis-diagnosed …` line assert a prefix of it (`tools/loop/tests/cases/report.sh:899`,
`:1147`) and keep passing unchanged.

**The red case** is `report#anAdoptedClosureSaysSo` (`tools/loop/tests/cases/report.sh:233`): a state with one
authored and one adopted closure must print both counts on the yield line, the state's own report and the live
`show`; the adopted row must read `adopted` where the authored one still reads `done`; and a state whose items carry
no `adopted` field must keep today's reading. The three mutation records 1065.1–3 remove one reader each and the case
goes red on every one (`evidence/mutation-1065.1.log`, `-2`, `-3`).

## What changes

- The yield line reads `closed N · of which adopted M` in all five places that print it, `M` counted from
  `adopted: true` and from nothing else.
- A record with no `adopted` key — every state written before the field existed — reports `of which adopted 0` and
  keeps reading `done` in its row.
- The row's outcome column says `adopted` for an adopted closure, so the dash beside it is read as *not measured*.

## Out of scope

- **Not the per-closure figure.** `closed N · of which adopted M` is a count of closures, not a cost per closure. The
  run's spend divided by its authored closures is a separate, new output and does not belong in this change.
- **No new fact is recorded.** The state's `adopted` field is the sibling change's; this one only reads it.
- The `--from-events` crosscheck's own reading of the same figures is untouched: it prints the record's numbers, and
  the field is the record's.

## Surface

`tools/loop/report.sh` (the derivation and three endings), `tools/loop/state.sh` (the two count sites and the row),
`tools/loop/tests/cases/report.sh` (the case), `tools/loop/tests/loop-case-index.sh` (its two index rows),
`tools/loop/tests/loop-mutations.sh` (the three records), `guidelines/Backlog.recipes.md` (the paragraph the
LOOP-ROUTE line names, naming the split) and `openspec/specs/agent-issue-loop/spec.md` (the requirement this change
adds, on archive).
