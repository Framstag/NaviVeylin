# Tasks — one definition per case; the rest is derived

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate: `tools/loop/tests/loop-selftest.sh`
(driver group while iterating, the full suite once). No Gradle build is owed (`guidelines/Build.md` §2, the scope
block); no device check is owed.

## 1. The declared set and dispatch are derived

- [ ] 1.1 `tools/loop/tests/loop-selftest.sh`, `loop-cases.sh` — derive the declared set and the dispatcher arm from
  `case_<group>_<name>()` definitions; refuse a body whose name does not match the shape.
  Satisfies `A case is declared once, by its own definition`.
  Verify: `bash tools/loop/tests/loop-selftest.sh --list | wc -l` equals the baseline, and
  `--case 'run#theTickPicksTheFirstReadyItem'` still runs.
- [ ] 1.2 `tools/loop/tests/cases/driver.sh` — `driver#aCaseFunctionDeclaresItself`,
  `driver#noCaseIsDeclaredWithoutABody`, `driver#everyCaseBodyIsDeclaredByItsDefinition`.
  Verify: three cases green via `--group driver`.
- [ ] 1.3 `tools/loop/tests/loop-mutations.sh` — one record per refusal (a body with no derived name; a declared name
  with no body). Revert-check each: apply mutation, the named case fails for the right reason, restore, rerun green
  (`tools/loop/tests/loop-mutations.sh --only <id>`).

## 2. Chunks are cut by the tool

- [ ] 2.1 `tools/loop/tests/chunk-cases.sh` — cut each group's ordered definitions at the 1 200-line bound; chunk
  files carry bodies only; `driver#aGroupIsCutByItsOwnTool` asserts the re-cut.
  Verify: `--group run` lists every `run#` case exactly once across chunks; the bound case passes.
- [ ] 2.2 `tools/loop/tests/loop-case-index.sh` — remove both regions once the derived set and dispatch are green.
  Verify: `driver#theCaseIndexIsItsOwnFile` and the selection cases pass against the derived set.

## 3. Debt follows the phase trace

- [ ] 3.1 `tools/loop/tests/loop-cases.sh`, `driver.sh` — resolve a case's owed files from its phase trace through
  `phases.tsv` owners, keeping the coarse helper/body set when no trace row exists; cases
  `driver#aCasesFileDebtFollowsItsRun`, `driver#aCaseWithoutATraceKeepsTheCoarseSet`.
  Satisfies `A case's file debt follows the phases its run reached`.
  Verify: `--files tools/loop/gate-arm.sh --list` selects a traced `run#` case that reached `gate`.
- [ ] 3.2 `tools/loop/tests/cases/*.sh` — remove the hand `# files:` comments group by group, re-running each
  group's `--files` selection after its group changes.
  Verify: `--files` selection sets for a sample of engine paths are equal before and after.
- [ ] 3.3 `guidelines/Backlog.md` §7, `guidelines/Backlog.recipes.md` §7c — name the derived declaration and debt.
  Verify: `bash tools/check-doc-routes.sh`; `bash tools/check-openspec-hygiene.sh`.

## 4. Close the change

- [ ] 4.1 `tools/loop/layout.tsv` — restate bounds for the files this change grows, and confirm the new cases are
  declared once.
  Verify: `driver#noEngineFileExceedsItsBound`, `driver#everyEngineScriptIsInTheTable`.
- [ ] 4.2 Run the full suite once and record the tally and total-case count in the change's evidence; name the
  device/Gradle exclusion (not owed).
  Verify: `bash tools/loop/tests/loop-selftest.sh` green.
