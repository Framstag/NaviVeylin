# Tasks — a closure the run adopted says so

Spec: `agent-issue-loop`, the added requirement "A closure the run adopted says so" (delta
`specs/agent-issue-loop/spec.md`). Scope: `tools/loop/**` and the shipped spec, so the gate owes the shell suites of
`tools/loop/tests/loop-selftest.sh` and the mutation check, and it is run once by this session.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/loop-cases.sh`: `state#anAdoptedClosureIsRecordedAsOne`, declared in the case index
  (`tools/loop/tests/loop-case-index.sh`), dispatched, and carrying its `# files:` declaration — `--adopted yes`
  records `true` beside the merge, a record written without the flag carries the key `null`, a second account carries
  the fact both ways with each item keeping one record, `--adopted maybe` exits `2` naming the value it takes, and the
  state file is left byte for byte as it was.
  *Verified*: red on `f4234e6a`, the base of the 27 Nov attempt that left the branch — an ancestor of this run's base
  `a74e0e72`, so the case fails before the fix and not because the two trees differ elsewhere —
  `tools/loop/tests/loop-selftest.sh --case state#anAdoptedClosureIsRecordedAsOne` fails with
  `loop: done: unknown argument --adopted`, log and XML in `evidence/red-on-base.{log,xml}` (the XML's own name for
  that run says "on the base commit"), and `evidence/case-files-declaration.log` for the declaration.

## 2. The writer

- [x] 2.1 `tools/loop/state.sh`: the `--adopted` arm in the parser (`tools/loop/state.sh:845`), one-value validation
  beside the other flags' (`tools/loop/state.sh:985`), the field in the new-record builder
  (`tools/loop/state.sh:1101`) and in the second-account join (`tools/loop/state.sh:1131`), `--arg adopted` at the
  jq call, and the flag documented in the `done` usage block.
  *Verified*: 1.1 asserts every half; `bash -n tools/loop/state.sh`.
- [x] 2.2 `tools/loop/leftovers.sh`: `adopt_finished_attempt`'s one `loop_state done` passes `--adopted yes`
  (`tools/loop/leftovers.sh:66`), with the reason beside it.
  *Verified*: 1.1 counts the flag once in the file both adoption paths go through.

## 3. The bound the file grew

- [x] 3.1 `tools/loop/layout.tsv`: `state.sh`'s bound moves from 1 788 to 2 258 — the header's own formula, the file's
  1 806 lines plus the quarter, rounded up — with the reason in the note cell.
  *Verified*: `driver#noEngineFileExceedsItsBound` and `driver#everyEngineScriptIsInTheTable` run green in the gate.

## 4. The change's own record

- [x] 4.1 The archived change carries the red-on-base and green-on-change runs of 1.1, the case-declaration run and
  `tools/loop/evidence-check.sh`'s own result.
  *Verified*: `PASS` on its C1–C6 (`evidence/evidence-check.log`).
- [x] 4.2 The gate was run over the landed tree and its record carried into `evidence/`.
  *Verified*: `LOOP-GATE: tests=1344 failures=0 errors=0` with `— base-red:
  tools/loop/tests/loop-selftest.sh --from-git a74e0e72…:1` beside it; the run's console is `evidence/gate.log`, whose
  `LOOP-GATE-TREE:` line names the revision and the change digest the gate measured (the identity
  `loop_change_identity` prints over the delta's files, `tools/loop/lib.sh:785`), the step tallies are
  `evidence/tallies/`, and the
  measurement the subtraction rests on is `evidence/gate-base-red.log`. The one case the first run failed,
  `usage#noUnguardedValueFlagRemains`, fails in the clean base tree at `a74e0e72` with the same three flags in
  `tools/route-hints.sh` and `tools/route-steps.sh`, files this diff does not touch: the base's own red, measured and
  subtracted, and filed as #1128 rather than repaired inside this delta. An earlier attempt's gate was red on
  `run#theWorkerPromptFitsItsBudget` (`the composed worker prompt is 29012 B, over the recorded bound of 29000 B`),
  whose output is in `.pi/issue-loop/items/1064/gate.log:865` and not retained in this change, so the item was re-gated
  instead of the bound being moved in this delta.

## 5. Handed to its parent

- [ ] 5.1 The mutation records (1064.1–3) and the guideline paragraph that names them belong to #1068, the parent of
  this item, which is blocked on it. Not this change's work and not in this delta.
