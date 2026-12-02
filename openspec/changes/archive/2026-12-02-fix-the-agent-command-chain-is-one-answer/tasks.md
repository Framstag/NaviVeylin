# Tasks — the agent-command chain is answered once, by the core

- LOOP-ROUTE: guidelines/BacklogTooling.md §11

## 1. The verb

- [x] 1.1 `tools/loop/core/AgentCommand.java` — the four candidates in the order they are read, the key that fired and
      `fired`, the three shapes (document, `--key`, `--candidates`), an empty class adding no candidate, and a call
      with no role refusing with exit 2.
      Verification: `tools/look.sh 'private static List<String> candidates' --path tools/loop/core/AgentCommand.java`
      names the chain, and `bash tools/loop/tests/loop-selftest.sh --case core#theAgentCommandChainIsOneAnswer` passes
      in this tree.
- [x] 1.2 `tools/loop/core/LoopCore.java:66` — the dispatch arm, its usage row at `:90`; `tools/loop/core/CaseList.java:42`
      — the case's one name; `tools/loop/core/Bounds.java:160` — `readProfile` opened to the package so the verb reads
      the profile the way its sibling does.
      Verification: `tools/look.sh 'readProfile' --path tools/loop/core/` names the two readers and no third, and
      `loop_core --help` prints the verb's row.
- [x] 1.3 `tools/loop/child.sh:129` — `child_agent_cmd_key` keeps its name, its comment and its two consumers
      (`tools/loop/child.sh:291`, `tools/loop/run.sh:245`) and asks the verb for the key at `:134`; the four-key `for`
      loop, the `head` cut and the class spelling are gone.
      Verification: `tools/look.sh 'loop_conf_value "$candidate"' --path tools/loop/child.sh` names no line, and
      `bash -n tools/loop/child.sh` is silent.

## 2. The case, red first

- [x] 2.1 `core#theAgentCommandChainIsOneAnswer` in `tools/loop/tests/loop-cases.sh:3405`, declaring the files it can
      reach at `:3406`, registered in the core's list (`tools/loop/core/CaseList.java:42`) and given its dispatch row
      (`tools/loop/tests/loop-case-index.sh:712`): the four candidates at a hyphenated role with a class and with no
      class, specificity as the order and not a second rule, a profile that records none of the chain, one line per
      answer, and the refusal for a call with no role.
- [x] 2.2 Red on the base: `FAIL core#theAgentCommandChainIsOneAnswer` — 1 of 1 cases failed, the core refusing an
      unknown verb — `evidence/red-on-base.log` (2026-12-02T12:26:21Z).
- [x] 2.3 Green in this tree: `PASS core#theAgentCommandChainIsOneAnswer` — `evidence/green-on-change.log`
      (2026-12-02T12:26:24Z).

## 3. The guards the chain carries

- [x] 3.1 Record 77.2 re-pointed from the shell `for` loop this change deleted to the hyphen cut that is now the head
      rule (`tools/loop/tests/loop-mutations.sh:840`), keeping `state#aRolesChildInheritsTheCommandOfTheRoleItBelongsTo`
      as its case: red when mutated, green once restored — `evidence/mutation-77.2.log` (2026-12-02T12:26:52Z).
- [x] 3.2 Record 1133.1 added for the role candidate (`tools/loop/tests/loop-mutations.sh:1691`), on the verb's own
      case: red when mutated, green once restored — `evidence/mutation-1133.1.log` (2026-12-02T12:26:57Z).
- [x] 3.3 `tools/loop/tests/cases/mutation.sh:65` — the file-set leg asserts the count it is scoped by rather than the
      path, so the new file that ties the cheapest does not red it: `PASS mutation#theFileSetLegScopesByTheCheapestFile`
      (`evidence/cases-3.log`), and every record still applies to the file it names
      (`evidence/mutation-check.log`, all 485 records).

## 4. The change's own evidence, then the gate

- [x] 4.1 Copy the logs into `evidence/`, run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-agent-command-chain-is-one-answer --root .` and fix
      what it reports (`evidence/evidence-check.log`); the delta's one id is already classified, so this step owes
      `tools/feature-list/specs.json` no row (`bash tools/gen-feature-list.sh --check-classification`: unclassified 0).
- [x] 4.2 Archive the change with the delta it merges (`openspec archive --yes`), then run the gate **once**
      (`./tools/loop/gate.sh`) — the tree it measures is the tree this change left, and its tally is the report's
      `LOOP-GATE` line.
