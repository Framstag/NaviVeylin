# Tasks — the adoption fact is falsified by three mutations

Spec: `agent-issue-loop`, the modified requirement "A closure the run adopted says so" (delta
`specs/agent-issue-loop/spec.md`). Scope: `tools/loop/tests/loop-mutations.sh` and `guidelines/Backlog.recipes.md` —
no compiled file and no engine line, so the build task is the structural check of the files this change edits and the
gate owes the loop's shell suites plus the mutation check. It is run once, by this session, after the archive.

## 1. The three records

- [x] 1.1 `tools/loop/tests/loop-mutations.sh`: record `1064.1` — `tools/loop/state.sh`, the key a new record is built
  with (`tools/loop/state.sh:1105`) rewritten to `adopted:null`, so an adoption reaches the record as no fact.
  *Verified*: red at the case's first assertion, `an adopted closure records the fact beside the merge it took (issue
  #1064)`, and green again after the restore.
- [x] 1.2 `tools/loop/tests/loop-mutations.sh`: record `1064.2` — `tools/loop/state.sh`, the join arm's write
  (`tools/loop/state.sh:1135`) reduced to `.adopted = .adopted`, so a second account carries nothing onto the record.
  *Verified*: red at `an account that carries the adoption writes it on a record that did not have it`, green after
  the restore.
- [x] 1.3 `tools/loop/tests/loop-mutations.sh`: record `1064.3` — `tools/loop/leftovers.sh`, the `--adopted yes` the
  one writer passes (`tools/loop/leftovers.sh:66`) dropped from the `done` call.
  *Verified*: red at `the one writer both adoption paths go through records the fact, and records it once`, green
  after the restore.
- [x] 1.4 The comment block above the three records names the case they falsify and the requirement issue #1064 wrote,
  and says why the ids are that requirement's number rather than this item's.
  *Verified*: the block is read by no tool and exists for the reader; `mutation#everyDeclaredRecordApplies` still
  reads the declared set from `MUTATIONS=(` and finds 3 more records.

## 2. The rule, and the delta that states it

- [x] 2.1 `guidelines/Backlog.recipes.md`, its Refusals, records and the landing section: the paragraph beside the
  883/58.2 one — the fact is three sites, the case reads all three, the mutations are 1064.1–1064.3, and what was
  measured before the change (no record naming the case over 2 160 lines).
  *Verified*: the section's own heading carries the id the route names, and the three ids the paragraph states are the
  three labels the mutation set declares.
- [x] 2.2 This change's delta: the requirement repeats the fact's three sites and adds the clause that each carries
  its own record, with the scenario "Dropping a site of the fact is noticed" naming the case.
  *Verified*: `openspec validate --strict` accepts the delta, and `bash tools/loop/evidence-check.sh
  openspec/changes/fix-the-adoption-is-falsified --root .` reports no failure.

## 3. The pass this change owes

- [x] 3.1 `bash tools/loop/tests/loop-mutations.sh --files tools/loop/state.sh tools/loop/leftovers.sh` — the three
  records red for their own reason, green again after each restore, and `not-noticed 0` / `restore-failures 0`
  (`evidence/mutation-1064.log`, copied beside the item).
- [x] 3.2 `bash tools/loop/tests/loop-selftest.sh --case state#anAdoptedClosureIsRecordedAsOne` — green on the change
  (`evidence/case-green.log`), the tree restored, so the records cannot pass by leaving the case red.
- [x] 3.3 The gate, run once, after the archive: `tools/loop/gate.sh` from the change root, its tally copied into
  `evidence/` and the item's own directory.

## 4. The record this change owes the tooling

- [x] 4.1 `tools/feature-list/specs.json`: one row for this change's own requirement id under
  `openspec/changes/fix-the-adoption-is-falsified/specs/` — `area` from `tools/feature-list/areas.json`, `userVisible`
  and `surfaces` from the requirement.
