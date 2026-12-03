# Design — the adoption fact is falsified by three mutations

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

The requirement issue #1064 added is a fact three sites write, and it was falsified by the case alone. A case that
was red on the base and green on the fix proves the fact was absent and is now present; it decides nothing about a
later edit that removes one of the three writes, because the case reads the sites together and no mutation record
removes them one at a time. `tools/loop/tests/loop-mutations.sh` carried no record naming
`state#anAdoptedClosureIsRecordedAsOne` over 2 160 lines, so each site — the key a new record is built with
(`tools/loop/state.sh:1105`), the join arm's write (`tools/loop/state.sh:1135`), the flag the writer passes
(`tools/loop/leftovers.sh:66`) — was revertible with the suite still green.

## The single fix

Three records in the mutation set, one per site, each asserting the case red for its own reason and green again after
an exact restore:

- `1064.1` — `tools/loop/state.sh`: the key the record is built with, `adopted:(if $adopted == "" then null else true
  end),` becomes `adopted:null,`. Red at the case's first assertion: an adopted closure reads `null` where it recorded
  `true`.
- `1064.2` — `tools/loop/state.sh`: the join arm `| .adopted = (if $adopted == "" then .adopted else true end)` becomes
  `| .adopted = .adopted`, so a second account carries nothing. Red where the case records an account that carries the
  fact onto a record that had none.
- `1064.3` — `tools/loop/leftovers.sh`: the `--adopted yes` the one writer passes is dropped from the `done` call. Red
  at the case's last assertion, which counts the flag where it stands in the one writer both adoption paths go through.

Plus the paragraph in `guidelines/Backlog.recipes.md`, in its Refusals, records and the landing section, that states
the rule and names the three ids, so a reader of the guideline knows which records own the fact.

## Blast radius

`tools/loop/tests/loop-mutations.sh` (+3 records, +1 comment block), `guidelines/Backlog.recipes.md` (+1 paragraph),
and the delta under this change. No engine line, no case, no fixture and no engine text changes, so the suite's
reading of the rule is untouched and the whole cost of the change is the mutation pass and its own check.

The mutation set is read by `mutation#everyDeclaredRecordApplies`, which runs `--check` over every record: a record
whose pattern no longer applies is `MUTATION-PATTERN-STALE` and reds the gate. Each pattern above is anchored to the
line's own indentation and to its whole text, so a moved or reworded site reds that case instead of silently matching
neighbouring text.

## Rollback

Revert the three records and the paragraph; nothing else reads them. The requirement's own clause ("each of those
three sites SHALL carry its own mutation record") is the only text that would then be false, and it is this change's
delta, so the revert is one commit.

## Alternatives eliminated

- **One record for the whole fact** (mutating, say, the key only): the three sites are independent writes and the case
  reads them in order, so one record leaves two of them revertible — the gap this item is filed for.
- **A new case for each site**: the case already reads all three (the key, the join both ways, the flag where it
  stands at `tools/loop/tests/cases/state.sh:944-991`), and a case is red on the base only once. A second case would
  assert the same facts again and would need its own base-red, which the tree cannot give it — the evidence this item
  has is measurement, not absence.
- **Reading the flag from `run.sh`'s pre-screen arm instead of `leftovers.sh`**: `run.sh` reaches `leftovers.sh`'s call
  for both adoption paths, which is why the case reads the flag in that one writer; a record against the caller would
  mutate a line the case does not read.
