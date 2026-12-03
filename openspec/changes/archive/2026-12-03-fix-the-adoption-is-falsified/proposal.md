# Fix: the adoption fact is falsified by three mutations

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed.** `tools/loop/tests/loop-mutations.sh` carries no record naming
`state#anAdoptedClosureIsRecordedAsOne`: `grep -n 1064 tools/loop/tests/loop-mutations.sh` returns nothing over
2 160 lines, while the sibling requirement it belongs to is a fact three sites write — the key a new record is built
with (`tools/loop/state.sh:1105`), the join arm a second account travels through (`tools/loop/state.sh:1135`) and the
flag the one writer passes (`tools/loop/leftovers.sh:66`). Each of the three is therefore revertible with its case
still green.

**Evidence.** The case is not the gap. It is declared at `tools/loop/tests/cases/state.sh:945` and reads all three
sites: the key the record is built with, the join in both directions, and the flag where it stands in the one writer.
It was red for the right reason before the fix — `state#anAdoptedClosureIsRecordedAsOne| loop: done: unknown argument
--adopted`, 2026-11-24T19:06:27Z, copied to `evidence/red-on-base-1064.log` — and a case that was red before the fix
and green after it decides nothing about a later drop of the field.

**Fix.** Three records beside the set's own shape (`tools/loop/tests/loop-mutations.sh:1049`), one per site — 1064.1
the key a new record is built with (`tools/loop/state.sh:1105`), 1064.2 the join (`tools/loop/state.sh:1135`), 1064.3
the flag the one writer passes (`tools/loop/leftovers.sh:66`) — and the rule paragraph at
`guidelines/Backlog.recipes.md`, in its Refusals, records and the landing section, beside the 883/58.2 paragraph
that states the same kind of rule for the refusal record. The paragraph names the three ids, so the records and the sentence land together or the document lies about
what exists. The ids are the requirement's own number because the records falsify the requirement issue #1064 added
and not a new rule.

**Surface.** `tools/look.sh 'anAdoptedClosureIsRecordedAsOne'` reports 38 matches in 23 files, and the tree's own are
the case body, its declared row and its requirement — the rest are archives and their gate logs. This change adds 3
mutation records, 1 guideline paragraph and 1 spec scenario, and rewrites no case, no engine line and no fixture.
