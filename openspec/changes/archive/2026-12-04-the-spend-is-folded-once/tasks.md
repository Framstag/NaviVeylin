# Tasks — the spend behind the core

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Depends on `loop-protocol-core-in-java` (#891) and
on `the-bounds-are-typed` (the pattern: one verb, one document, the callers read it).

## 1. `spend`

- [x] 1.1 `Spend.java`: one fold per item's stream → turns, tokens, context worst case, tool calls, per role and
  phase, the share after the first gate, and a `rotation` field. **Java** case `core#theSpendIsFoldedOnce` over a
  fixture stream, and `core#aRotatedStreamIsALowerBound` over a rotated one.
- [x] 1.2 `report.sh`'s spend lines read the verb; the lines are byte-identical on a fixture stream. Verify: a saved
  report from before the change and one after, compared with `diff`.
- [x] 1.3 The report's line gains the rotation note where `spend` names one, using the wording the rotated child
  stream already uses.
- [x] 1.4 Retire the `jq` expressions the verb replaces; record the count per engine file in the evidence.

## 2. Documents and evidence

- [x] 2.1 No guideline re-sums an event stream today, and `Build.md` §10k is the route-row census rather than a
  spend recipe: check `guidelines/` once for a reader of a run's numbers and point it at the spend verb, or record
  in the evidence that none exists (measured 2026-12-04: none).
- [x] 2.2 Record in the evidence: the `jq` sites retired and the before/after report.

## 3. Verification

- [x] 3.1 Full suite green, with its case count (both sources), wall time and compile line recorded.
- [x] 3.2 Revert-check for the rotation note: drop the `rotation` field and `core#aRotatedStreamIsALowerBound` must
  fail; restore, forced green.
- [x] 3.3 File every unrelated defect this work finds with `.pi/skills/create-issue`.

LOOP-ROUTE: guidelines/Backlog.md §7

## Evidence — 2026-12-04

**The fold is the same fold.** Over every item stream this machine kept (156 files under `.pi/issue-loop/items/*/`),
the retired `jq` expression and `loop-core spend` print **byte-identical** documents. The two that differed at the
first run found two real defects in the port, both fixed: a read named only in its `toolCall` block (no
`tool_execution_start`) was not counted, and a session's gate call was never classified, which left `afterGate` null.

**Retired.** `tools/loop/state.sh`: 1 813 → 1 592 lines; `child_usage_json` 249 → 34. One `jq` fold removed; the two
`jq` reads `state.sh` still makes are `cmd_queue`'s, untouched.

**The records.** `1121.1` (the rotation field dropped) plus nine records re-pointed from the retired block at
`Spend.java` — `78.3`, `96.1`, `267.2`, `832.1`, `832.3`, `855.3`, `864.1`, `256.1`, `role-model.1` — each
red-then-green on the shipped case that guarded the `jq` line it used to name. `loop-mutations.sh --check`: 499 records
apply.

**The suite.** `loop-selftest.sh --from-git d9f84f45` — **622 cases, all passed, 1 835.94 s** (JDK 21, offline, no
token, no sandbox). That run is the gate's base-red measurement: no shipped case changed verdict, and the two new core
cases run from the commit's own tree.

**Compile.** `javac --release 17` over `tools/loop/core/*.java`, 20 classes, no warning in the compiler's own output.

**Guidelines.** No file under `guidelines/` re-sums an event stream (measured 2026-12-04): `Build.md` §10k is the
route-row census, and the spend figures are read from the state the run writes, so nothing there needs re-pointing.
