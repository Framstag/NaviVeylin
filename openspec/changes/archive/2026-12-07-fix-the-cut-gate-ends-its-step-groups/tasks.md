# Tasks — the cut gate ends the step groups it started

## 1. The red case, first

- [x] 1.1 Add `case_gate_aGateEndedAtItsBoundEndsTheStepGroups` to `tools/loop/tests/cases/gate.sh` and its name to
  the `gate` group's list, with a `# files:` first line naming `tools/loop/gate.sh tools/loop/lib.sh
  tools/loop/loop.conf`. The case starts a gate whose step starts a worker and waits on it, ends the gate with
  `timeout 5` exactly as `gate_the_kept_work` ends one, and asserts that no process of the step outlives the gate.
  **Verification**: `bash tools/loop/tests/loop-selftest.sh --case
  gate#aGateEndedAtItsBoundEndsTheStepGroups` — `FAIL gate#aGateEndedAtItsBoundEndsTheStepGroups`, `1 of 1 cases
  failed`, three processes still standing, on the tree before task 2 (`evidence/case-red.log`).

## 2. The fix

- [x] 2.1 In `tools/loop/gate.sh`, replace the one-line EXIT trap with `gate_end_steps` over every slot's `st_pid`
  (`loop_end_group`, guarded by `declare -p st_pid`) and `gate_end_on_exit` — groups first, then
  `gate_release_tally`, then `rm -rf "$gate_tmp"`. **Verification**: the same case, now
  `PASS gate#aGateEndedAtItsBoundEndsTheStepGroups` (`evidence/case-green.log`); `bash -n tools/loop/gate.sh` clean.

## 3. The rule the tree states

- [x] 3.1 Ship the delta to `openspec/specs/agent-issue-loop/spec.md` — a third scenario under "A gate step is
  bounded, and the step that overran is named", naming the case. **Verification**: `bash
  tools/loop/evidence-check.sh openspec/changes/fix-the-cut-gate-ends-its-step-groups --root .` —
  `evidence-check: PASS` with C6 resolving `LOOP-ROUTE`'s id against `guidelines/Backlog.recipes.md`'s own heading.
  `openspec validate … --strict` reports only the `>500 characters` warning the shipped requirement already carries
  (the shipped spec exits 1 for it with no change applied).

## 4. The classification

- [x] 4.1 No `tools/feature-list/specs.json` row is owed: the delta names no spec id this change introduces —
  `agent-issue-loop` is already classified `{"area": "build-tooling", "userVisible": false, "surfaces": []}`
  (`tools/feature-list/specs.json:8`). **Verification**: `tools/feature-list/specs.json` read at that line.

## 5. The gate

- [x] 5.1 Run `./tools/loop/gate.sh` once from the change root, detached, and poll its log for the `LOOP-GATE:`
  line. **Verification**: the gate line in the item's report.
