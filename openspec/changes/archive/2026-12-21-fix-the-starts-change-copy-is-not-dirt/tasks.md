# Tasks — The start's own change copy is not dirt

- [x] 1.1 Exclude the named change's copy path from the dirty-tree guard in `cmd_start_item`; verify `run#theItemsOwnChangeCopyIsNotDirt` passes.
- [x] 1.2 Update the `worktree.sh` bound in `tools/loop/layout.tsv`; verify `driver#noEngineFileExceedsItsBound`.
- [x] 1.3 State the rule in `guidelines/Backlog.recipes.md` section 7d; verify `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh`.
- [x] 2.1 Red case `run#theItemsOwnChangeCopyIsNotDirt` fails on HEAD — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (tests="1" failures="1").
- [x] 2.2 Revert-check mutation `1532.1` in `tools/loop/tests/loop-mutations.sh`: the case goes red when the copy exclusion is mutated, then green on restore — `evidence/mutation-1532-1.log`.
- [x] 2.3 The case passes after the change — `evidence/after-change.log`, `evidence/after-change.xml` (tests="1" failures="0").
- [x] 3.1 Structural checks the gate's plan names run before the gate — `evidence/structural-checks.log`.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-starts-change-copy-is-not-dirt --root .` passes.
- [x] 3.3 `openspec validate fix-the-starts-change-copy-is-not-dirt --strict` passes.
