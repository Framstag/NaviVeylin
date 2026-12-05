# Fix: the engine's phases are declared in a table

- LOOP-ROUTE: guidelines/Backlog.md §7

## Why

**Observed.** The engine declares two things about itself: `tools/loop/layout.tsv` — one row per script under
`tools/loop/` with its bound, the order the entry sources it at, the functions it owns and the kinds it prints — and
`tools/loop/shared.tsv`, one row per name one file assigns and another reads. `guidelines/Backlog.md:416` says so in
those words: *two* files describe the engine before a person edits it. The entry's own phases are the third thing a
person needs and the only one nothing declares: `tools/loop/run.sh:750, 759, 807, 1220, 1346, 1473, 1625, 2034, 2038,
2110, 2157` print a line with `progress`, and which phase each line announces, in what order, and which file's body
performs it exists only as those eleven call sites.

**The mechanism, in one sentence.** The engine's phase list is a fact that lives only in the entry's own lines, so a
unit that adds or moves a phase edits `tools/loop/run.sh` and the prose beside it, and no case reads the result: the
table that would refuse a missing, doubled or misordered phase does not exist.

## What Changes

**What the item delivers.** `tools/loop/phases.tsv` beside `layout.tsv`, one row per line the entry prints with
`progress`, `note` excluded — `name`, `owner`, `reads`, `writes`, `statuses`, `order` — with the eleven rows the item's
recorded decision fixes (`recorded: 2026-12-04T23:00:23Z`, Option 1: one row per non-`note` site in the entry's own
order, so `item` carries three rows and `commit` four). Five readers in `tools/loop/tests/loop-cases.sh`
(`phases_rows`, `phases_sites`, `phases_row_refusals`, `phases_owner_refusals`, `phases_order_refusals`), and the three
structural cases the item names extended to read them: `driver#everyEngineScriptIsInTheTable` gains the row-count and
owner check, `driver#anOwnedFunctionIsInItsOwnersFile` the body behind an owner, `driver#theSourceOrderIsDeclared` the
order against the entry's own sites. **Nothing in `run.sh` moves**: the table names the phases the engine has, at the
lines it has them, so a wrong row reddens a case and never a run.

**The red test.** `driver#everyEngineScriptIsInTheTable` with `LOOP_ENGINE` at the base commit's `tools/loop` —
`evidence/red-on-head.log`: `FAIL driver#everyEngineScriptIsInTheTable`, because the base has no phase table and the
case's first assertion reads `phases.tsv: the engine has no phase table`.

**Surface.** `tools/look.sh 'phases.tsv'` — 1 table added (`tools/loop/phases.tsv`), 5 readers added in
`tools/loop/tests/loop-cases.sh`, 3 case bodies extended in `tools/loop/tests/cases/driver.sh`, 3 mutation records
added in `tools/loop/tests/loop-mutations.sh`, 2 bounds raised in `tools/loop/layout.tsv`. The three cases declare
`tools/loop/phases.tsv` in their `# files:` line, so a delta to the table selects exactly them.

## What does not change

`run.sh`'s lines, the engine's behaviour, and the two declaration files already shipped: `layout.tsv` gains no row
(a `.tsv` is not a script) and `shared.tsv` is untouched.
