# Tasks — the report says which of its closures the run adopted

Spec: `agent-issue-loop`, the added requirement "The report says which of its closures the run adopted" (delta
`specs/agent-issue-loop/spec.md`). Scope: `tools/loop/**` and `guidelines/Backlog.recipes.md`, so the gate owes the
loop's shell suites and the mutation check, and it is run once by this session.

## 1. The red case, before the readers

- [x] 1.1 `tools/loop/tests/cases/report.sh`: `report#anAdoptedClosureSaysSo` — a state with one authored and one
  adopted closure prints `closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0 · cut 0 · of which adopted 1` on the
  report's yield line, on the state's own report and on the live `show`, the adopted row reads `adopted` and the
  authored one `done`, and a state with the `adopted` key removed prints `of which adopted 0` with both rows reading
  `done`. Declared in `tools/loop/tests/loop-case-index.sh` and dispatched from there, carrying its own `# files:`
  declaration.
  *Verified*: the yield line is taken whole with `grep -m1 '^closed '`, not matched anywhere in the report — the
  first form passed with the derivation mutated, because the record's crosscheck of the same numbers satisfied the
  substring (`design.md`, "what it does not cover").
- [x] 1.2 `tools/loop/tests/loop-mutations.sh`: records 1065.1 (`tools/loop/report.sh`, the derivation at `:152`),
  1065.2 (`tools/loop/state.sh`, the split in the `show` and run-report count lines) and 1065.3 (`tools/loop/state.sh`,
  the row's outcome column), each removing one reader.
  *Verified*: `bash tools/loop/tests/loop-mutations.sh --only '1065.1 1065.2 1065.3'` — red 3, not-noticed 0,
  restore-failures 0 (`evidence/mutation-1065.log`); each red names the reader that lost its split.

## 2. The readers

- [x] 2.1 `tools/loop/report.sh`: `adopted_closed` counted from `adopted: true` (`tools/loop/report.sh:152`) and
  printed after `cut N` at the three endings of the yield line (`:286`, `:289`, `:293`).
  *Verified*: 1.1's yield-line assertion and record 1065.1.
- [x] 2.2 `tools/loop/state.sh`: the split in the live `show`'s progress line (`tools/loop/state.sh:357`), in the run
  report's yield line (`tools/loop/state.sh:1653`) and in the table's outcome column (`tools/loop/state.sh:1722`,
  `adopted` where the record carries the field, `.result` otherwise).
  *Verified*: 1.1's `show` and run-report assertions and records 1065.2, 1065.3.

## 3. The rule the change owes

- [x] 3.1 `guidelines/Backlog.recipes.md` (the section the LOOP-ROUTE line names, the report's own): the paragraph naming the split, the two figures the item measured, why
  the dash keeps meaning *not measured*, and the reading a record written before the field keeps.
  *Verified*: the section carries the paragraph (`tools/look.sh 'of which adopted' --path guidelines/Backlog.recipes.md`);
  `LOOP-ROUTE` in `proposal.md` names it and `tools/loop/evidence-check.sh` resolves the id.

## 4. The evidence, and the gate

- [x] 4.1 `evidence/green-on-change.log` — the case passing on the change.
- [x] 4.2 `evidence/mutation-1065.log` — the three records, red on each reader and green again after every restore.
- [x] 4.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-report-splits-the-adopted-closures --root .`
  from the change root — `evidence/evidence-check.log`.
- [x] 4.4 `./tools/loop/gate.sh` once, detached and polled, its log at the item's `gate.log` and copied to
  `evidence/gate.log`; the XMLs it writes for the cases this change touches copied beside it.
