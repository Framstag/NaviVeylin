# Tasks — a compiled delta asks only its module

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/BuildEvidence.md` §4b for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/gate.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `gate#aCompiledPackageMoveAsksOnlyItsModule`: the project's profile copied into a fixture project, a package move
      under `app/src/main/java/...`, and then one under `architecture/src/main/kotlin/...`; the plan names each module's
      task and never `./gradlew test ...` whole. Verify:
      `bash tools/loop/tests/loop-selftest.sh --case gate#aCompiledPackageMoveAsksOnlyItsModule` fails on the base
      with `'./gradlew :app:testMobileDebugUnitTest ...' not found` — `evidence/red-on-HEAD.log` and
      `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T06:34:51Z`). — *spec: "The profile narrows a
      compiled delta by module and spans back to the whole command", scenario "A delta inside one module asks only that
      module's task".*
- [x] 1.2 `tools/loop/tests/cases/gate.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `gate#aCompiledDeltaSpanningModulesAsksTheWholeCommand`: a delta under `auto/src` and `core/src` asks the whole
      command and neither module task, and a module path beside `app/build.gradle.kts` does the same. Row, arm and
      `# files:` line as above. — *spec: same requirement, scenario "A delta spanning two modules asks the whole
      command".*
- [x] 1.3 Run `bash tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` first: a case
      that writes a `# files:` line the driver cannot resolve is refused in seconds, not by the suite at the end of the
      gate.

## 2. The engine and the profile

- [x] 2.1 `tools/loop/gate.sh` — `owe_compiled` records the distinct pairs its compiled paths match; one pair owes that
      pair's command through `compiled_pair`, more than one pair owes only the last pair's command (the profile's
      fallback), and the pre-flight still owes every pair once each. Verify: both new cases and
      `gate#aCompiledPathAsksTheCommandItsTreeOwns`, `gate#theBaseRedOwesEveryCompiledCommand` pass.
      — *spec: "The profile narrows a compiled delta by module and spans back to the whole command".*
- [x] 2.2 `tools/loop/loop.conf` — rewrite `LOOP_GATE_COMPILED_CMD` with the per-module pairs before the `*` fallback
      and update the comment above it. Verify: both new cases pass. — *spec: both new scenarios.*
- [x] 2.3 `tools/loop/layout.tsv` — raise gate.sh, `tests/cases/gate.sh` and `tests/loop-case-index.sh` bounds to their
      new lengths and record issue #1313's addition in each note; keep the `owns` cell unchanged. Verify:
      `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` passes.

## 3. Documents, mutation and evidence

- [x] 3.1 `guidelines/BuildEvidence.md` §4b — state the module-scoped pairs and the span fallback, replacing the
      paragraph that says `app/src/main` and `app/src/test` make the last pair `*`. — *structural check: the section's
      headings are unchanged, so `LOOP-ROUTE: guidelines/BuildEvidence.md §4b` still resolves.*
- [x] 3.2 `openspec validate fix-a-compiled-delta-asks-only-its-module --strict` passes.
- [x] 3.3 `tools/loop/tests/loop-mutations.sh` — add record `1313.1` whose mutation disables the span fallback so a
      two-module delta owes a module task instead of the whole command; its case is
      `gate#aCompiledDeltaSpanningModulesAsksTheWholeCommand`. Run
      `bash tools/loop/tests/loop-mutations.sh --only 1313.1` and copy the log into `evidence/`.
- [x] 3.4 Copy the red and green logs/XMLs into `evidence/` and
      `/home/tim/projects/NaviVeylin/.pi/issue-loop/items/1313`, run
      `bash tools/loop/evidence-check.sh <change dir> --root .` and fix what it reports.

## 4. Completion

- [x] 4.1 No compiled file is touched: the delta is shell, profile and prose, so the structural check is `bash -n` over
      the edited shell files and the structural checks the gate's plan names, not a build. State that in the report
      rather than running a build "for completeness".
- [x] 4.2 Run the cases the change reaches and copy the XMLs/logs into `evidence/` and the item directory.
- [x] 4.3 Classify this delta in `tools/feature-list/specs.json` if the requirement carries no id (the spec
      `agent-issue-loop` is already classified), archive the change, then run `./tools/loop/gate.sh` once — the gate
      is this change's own last phase.
