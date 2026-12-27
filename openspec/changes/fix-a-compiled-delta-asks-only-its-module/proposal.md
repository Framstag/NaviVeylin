# Proposal — a compiled delta asks only its module

- LOOP-ROUTE: guidelines/BuildEvidence.md §4b

## Why

**Root cause.** `tools/loop/loop.conf:1235-1236` writes `LOOP_GATE_COMPILED_CMD` as only two rows — one pair for
`app/src/automotive/*` and one `*` fallback — so every other compiled path, including a package move under
`app/src/main/java/...`, matches `*` and owes `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache` whole. The
pair-list engine (`tools/loop/gate.sh:358-408`) reads a path's first matching pair independently and has no span
fallback, so adding narrower module rows alone would owe several module tasks for one multi-module delta instead of
the whole-repository command.

**Evidence, verified against the tree (issue #1313).** On base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872`,
`tools/loop/loop.conf:1235` is the two-pair value above and `tools/loop/gate.sh:373-396` is `owe_compiled`; a delta
whose only compiled path is a package move under one module still names the whole suite. The red case
`gate#aCompiledPackageMoveAsksOnlyItsModule` fails on the base with
`'./gradlew :app:testMobileDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache' not found in: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`
— XML `tests="1" failures="1"` (`2026-12-20T06:34:51Z`), recorded in `evidence/red-on-HEAD.log` and
`evidence/red-on-HEAD.xml`. The guard case `gate#aCompiledDeltaSpanningModulesAsksTheWholeCommand` is green on the
base because the whole command is then the only row; it guards the fallback once module rows exist.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the compiled step's command
selection (existing requirement "A compiled path owes the command the profile names for its own tree"); this change
adds the requirement "The profile narrows a compiled delta by module and spans back to the whole command" beside it.
`guidelines/BuildEvidence.md` §4b "Which flavors and suites a run must cover" carries the project's mapping and the
rule this change narrows. The flavour scoping of #945 stays; this change adds the module scoping and the span
fallback.

**Surface counted before the plan.**
`./tools/look.sh 'compiled_pair|owe_compiled|compiled_is_pair_list'` → 19 matches in 5 files, against
`LOOP_CHILD_TURNS_MAX_WORKER=300` (`tools/loop/loop.conf:251`): 2 cases added, 1 index row pair added, 1 engine
function edited, 1 profile row rewritten, 1 guideline paragraph edited, 1 spec requirement added, 1 mutation
record added, 3 layout rows realigned.

## Impact

- `tools/loop/gate.sh` — `owe_compiled` falls back to the last pair's command when a delta matches more than one pair.
- `tools/loop/loop.conf` — `LOOP_GATE_COMPILED_CMD` gains per-module pairs before the `*` fallback.
- `tools/loop/tests/cases/gate.sh`, `tools/loop/tests/loop-case-index.sh` — the two new cases and their arms.
- `tools/loop/tests/loop-mutations.sh` — one record for the span fallback.
- `tools/loop/layout.tsv` — gate.sh's bound and note.
- `guidelines/BuildEvidence.md` §4b — the project's compiled-step mapping and the span rule.
- `openspec/specs/agent-issue-loop/spec.md` — the added requirement and two scenarios.

No Android code or build file is touched, so the change is additive to the gate's selection and breaking only to the
old whole-suite cost: the pipeline remains the floor, as the issue's bound states. Rollback is replacing
`LOOP_GATE_COMPILED_CMD` with the single whole-repository command and restoring the old `owe_compiled` arm.
