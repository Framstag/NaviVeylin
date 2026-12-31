# Tasks — derive the declarations, keep only the decisions

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate: `tools/loop/tests/loop-selftest.sh`
(focused groups `driver` and `core` while iterating, the full suite once before complete). No Gradle build is owed —
the delta touches no compiled Android or Java build target (`guidelines/Build.md` §2, the scope block).

## 1. The derived view in the core

- [ ] 1.1 `tools/loop/core/Tables.java` + `LoopCore.java` — a `tables` verb printing `owns`, `order`, `kinds`,
  `shared` and phase owners from the engine sources; refusal naming the shape when a source is unparsable.
  Satisfies `The engine's declarations are derived from its sources`.
  Verify: `bash tools/loop/core/… tables owns` names every `foo() {` line in the owner files.
- [ ] 1.2 `tools/loop/core/Cases.java` / `tools/loop/tests/loop-cases.sh` — cases for each shape the parser handles
  (exported, readonly, one-line function, a name read from two files) and for the unparsable refusal.
  Verify: cases listed by `loop_core --cases` and green.

## 2. The comparator cases read the derived view

- [ ] 2.1 `tools/loop/tests/cases/driver.sh` — `driver#theOwnersAreDerivedFromTheFunctions`,
  `driver#anOwnedFunctionIsDerivedFromItsDefinition`, `driver#theSourceOrderIsDerivedFromTheEntry`,
  `driver#theSharedNamesAreDerivedFromTheirAssignments`, `driver#theEmittedKindsAndPhasesAreDerived`: each reads the
  verb's output and the tree, no table.
  Verify: `bash tools/loop/tests/loop-selftest.sh --group driver --group core` green.
- [ ] 2.2 `tools/loop/tests/cases/driver.sh` — `driver#noDeclarationTableIsCheckedIn` and
  `driver#theDerivedViewLeavesNoFile`: a committed copy of a derived column fails naming table and column; clean
  checkout carries no derived file. Satisfies `No checked-in copy of the derived facts exists`.
  Verify: the two cases green; `git ls-files tools/loop` lists no derived file.
- [ ] 2.3 `tools/loop/tests/loop-mutations.sh` — one record that drops an owner from the derived output and requires
  `driver#theOwnersAreDerivedFromTheFunctions` to fail. Revert-check: apply the mutation, confirm that case fails for
  the right reason, restore, rerun green with `-PforceTests --no-build-cache` not applicable here (shell gate:
  `bash tools/loop/tests/loop-mutations.sh --only <id>` red then green).
  Verify: record output in the change's evidence.

## 3. Delete the hand copies

- [ ] 3.1 `tools/loop/layout.tsv`, `tools/loop/shared.tsv`, `tools/loop/phases.tsv`, `tools/loop/events.tsv` —
  delete `owns`, `kinds`, `order` cells, `shared.tsv` and `phases.tsv`, and the owners/renderers regions of
  `events.tsv`; restate `layout.tsv` bounds for the files this change grows.
  Verify: `driver#everyEngineScriptIsInTheTable`, `driver#theSharedNamesAreDeclared` and their siblings still run,
  now against the derived view; the tables carry no copied cell.
- [ ] 3.2 `guidelines/Backlog.md` §7 and `guidelines/BuildGate.md` §2a — the paragraphs that name the tables as hand
  declarations now name the derived view. Verify: `bash tools/check-doc-routes.sh`.
- [ ] 3.3 Confirm the suite still passes after the deletions and name any exclusion (device and Gradle build are not
  owed; the full loop suite is the gate).
  Verify: `bash tools/loop/tests/loop-selftest.sh` green, tally recorded in evidence.
