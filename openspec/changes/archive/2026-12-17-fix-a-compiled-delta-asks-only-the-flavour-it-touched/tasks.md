# Tasks — a compiled delta asks only the flavour its own tree owns

## 1. The red case

- [x] 1.1 `tools/loop/tests/cases/gate.sh`: add `gate#aCompiledPathAsksTheCommandItsTreeOwns` — a fixture profile whose
  `LOOP_GATE_COMPILED_CMD` is written as one flavour's source set at `…|flavour-task` followed by `*|whole-tree-task`, a
  delta whose only compiled path is `app/src/automotive/AndroidManifest.xml`, and then one under `app/src/main/`; the
  plan names `flavour-task` alone for the first and `whole-tree-task` for the second, never the pair text. Add its row
  to `loop_shell_cases()`, its arm to `loop-case-index.sh` and its `# files:` line. — *spec: "A compiled path owes the
  command the profile names for its own tree", scenario "A compiled path owes the first pair its tree matches".*
- [x] 1.2 `tools/loop/tests/cases/gate.sh`: add `gate#theBaseRedOwesEveryCompiledCommand` — the same two-pair profile,
  the pre-flight narrowed to the second pair's command (`--base-red --base <sha> --step 'printf whole-tree-task'`),
  which HEAD refuses with `names a command no pair of this profile owes`. Row, arm and `# files:` line as above. —
  *spec: same requirement, scenario "The pre-flight owes every compiled command the profile names".*
- [x] 1.3 Run `bash tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` first: a case
  that writes a `# files:` line the driver cannot resolve is refused in seconds, not by the suite at the end of the
  gate. Then run both new cases.

## 2. The engine

- [x] 2.1 `tools/loop/gate.sh`: add `compiled_is_pair_list()` (the shape read off the value: a `|` means pairs),
  `compiled_pair()` (the first pair whose glob matches a path, `{base}` substituted as `owe_pairs` substitutes it) and
  `owe_compiled()` (that command once per distinct command, or every command the value names once each when asked for
  `every`), beside `owe_package`. — *verified by 1.1.*
- [x] 2.2 `tools/loop/gate.sh`: replace the delta arm's single command with `owe_compiled`, and the `--base-red` arm's
  bare command line with `owe_compiled every`, so the pre-flight owes every pair. — *verified by 1.1 and 1.2.*
- [x] 2.3 `tools/loop/gate.sh`: describe the two shapes at the header line that names the key.
- [x] 2.4 `tools/loop/lib.sh`: strip the glob from the value in `gate_check_programs` the way the two suite lists are
  stripped, so a hand-run flavour task is still counted as a gate program. — *verified by the existing `run` cases that
  bound a child's hand-run checks.*

## 3. The profile, the rule and the cases the value reaches

- [x] 3.1 `tools/loop/loop.conf`: write `LOOP_GATE_COMPILED_CMD` as pairs — `app/src/automotive/*` →
  `./gradlew :app:testAutomotiveDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache`, then `*` → the
  whole-repository command it carried before — with the reasoning beside it: the flavour is the only compiled tree that
  belongs to one variant, and `--no-build-cache` is kept because it is what makes the step a fresh measurement. —
  *verified by 1.1.*
- [x] 3.2 `guidelines/BuildEvidence.md` §4b: one rule stating that the compiled step may be written as
  `<glob>|<command>` pairs, that the profile's order is the priority, and that a compiled path no pair claims owes the
  `*` pair. The section already owns the flavour question and names `LOOP_GATE_COMPILED_CMD`. — *structural check: the
  section's headings are unchanged, so `LOOP-ROUTE: guidelines/BuildEvidence.md §4b` still resolves.*
- [x] 3.3 `tools/loop/tests/cases/gate.sh`: realign the three cases that compare the plan against the profile's compiled
  value (`:1375`, `:1405`, `:1825`) to take the last pair's command out of it, so an `assert_contains` still names a
  command instead of passing on a substring that no plan can carry. — *verified by those three cases.*
- [x] 3.4 `tools/loop/tests/loop-mutations.sh`: one record whose mutation drops the pair matcher's `return 0`, so every
  matching pair is named and a delta in one flavour's source set asks the whole-repository command too; its case is
  `gate#aCompiledPathAsksTheCommandItsTreeOwns`.

## 4. Completion

- [x] 4.1 No compiled file is touched: the delta is shell, profile and prose, so the structural check is `bash -n` over
  the three shell files and `bash tools/loop/evidence-check.sh <change dir> --root .`, not a build. State that in the
  report rather than running a build "for completeness".
- [x] 4.2 Run the cases the change reaches and copy the mutation log into `evidence/`.
- [x] 4.3 Classify this delta in `tools/feature-list/specs.json` if the requirement carries no id, archive the change,
  then run `./tools/loop/gate.sh` once — the gate is this change's own last phase.
