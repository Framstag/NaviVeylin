# Evidence — a compiled delta asks only the flavour its own tree owns

## The cases

`gate#aCompiledPathAsksTheCommandItsTreeOwns` and `gate#theBaseRedOwesEveryCompiledCommand`, both in
`tools/loop/tests/cases/gate.sh`, declared in `loop_shell_cases()` and dispatched by
`tools/loop/tests/loop-case-index.sh`.

The first writes a fixture profile whose compiled step is a pair list — `app/src/automotive/*|flavour-task` then
`*|whole-tree-task` — and asks the gate what two deltas owe: one whose only compiled path is
`app/src/automotive/AndroidManifest.xml`, and then one under `app/src/main/`. Without the change the plan names
`whole-tree-task` for the first delta and `flavour-task` is absent; with it, the flavour's task alone for the first and
the `*` pair's command for the second.

The second writes two pairs and asks the pre-flight for the measurement narrowed to the second pair's command
(`--base-red --base <sha> --step 'printf whole-tree-task'`). Without the change that narrowing is refused with
`names a command no pair of this profile owes`; with it the measurement completes.

## Falsification — both records, both halves

`bash tools/loop/tests/loop-mutations.sh --only 945.1` and `--only 945.2`; the logs are
`/home/tim/projects/NaviVeylin/.pi/issue-loop/items/945/mutations-945.1.log` and `…/mutations-945.2.log`.

```
RED    945.1  gate#aCompiledPathAsksTheCommandItsTreeOwns   (the pair matcher letting the first pair claim every path instead of the pair whose glob matches, so a delta in the shared tree asks the flavour task and never the whole-repository command (issue #945)) [642 ms]
       2026-12-17T10:12:56Z — case log line 1: a tree no flavour owns falls through to the pair that claims it: flavour-task
restore 945.1 gate#aCompiledPathAsksTheCommandItsTreeOwns green again

red-when-mutated: 1 · not-noticed: 0 · restore-failures: 0
```

```
RED    945.2  gate#theBaseRedOwesEveryCompiledCommand   (the pre-flight consulting the delta paths instead of the pairs the profile names, so a compiled command no delta of this tree touches is owed by nothing (issue #945)) [631 ms]
restore 945.2 gate#theBaseRedOwesEveryCompiledCommand green again

red-when-mutated: 1 · not-noticed: 0 · restore-failures: 0
```

## The green cases

Run one at a time with `bash tools/loop/tests/loop-selftest.sh --case <name>`; each printed `PASS`:

- `driver#everyCaseDeclaresTheFilesItCanReach` — the declaration the gate asks first, run before anything else here.
- `gate#aCompiledPathAsksTheCommandItsTreeOwns`
- `gate#theBaseRedOwesEveryCompiledCommand`
- `gate#anArchivedArtefactOwesNoBuild`
- `gate#aModuleResourceOwesTheBuild`
- `gate#theDeclarationCaseIsOwedFirst`

The last three are the cases that compare the plan against the profile's compiled value; they pass with the value now a
pair list because each takes the last pair's command out of it.
