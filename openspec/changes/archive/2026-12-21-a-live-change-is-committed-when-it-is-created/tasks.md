# Tasks — A live change is committed with the item that planned it

- [x] 1.1 Remove `openspec/changes/*/` and its two-exception comment from `.gitignore`; verify `git check-ignore openspec/changes/x` reports nothing.
- [x] 1.2 Write `x-issue: <N>` into the copied `.openspec.yaml` in `copy_named_change` when the field is absent; verify with `run#aCreatedChangeIsCommittedWithTheItem`.
- [x] 1.3 Treat the change family as no child's write in `loop_is_ignorable_write`; verify the project-tree check ignores an untracked source copy.
- [x] 1.4 Remove the project-tree source copy after the item's first commit carries the change and emit `change-source-removed`; verify the event row with `tools/loop/events.tsv` and the case.
- [x] 1.5 Update `guidelines/Backlog.md` section 6 with the three facts the run now carries.
- [x] 2.1 Red case `run#aCreatedChangeIsCommittedWithTheItem` fails on HEAD — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (tests="1" failures="1").
- [x] 2.2 Revert-check mutation `1455.1` in `tools/loop/tests/loop-mutations.sh`: the case goes red when the source removal is mutated, then green on restore — `evidence/mutation-1455-1.log`, `evidence/mutations-check.log`.
- [x] 2.3 The case passes after the change — `evidence/after-change.log`, `evidence/after-change.xml` (tests="1" failures="0").
- [x] 3.1 Structural checks the gate's plan names run before the gate — `evidence/structural-checks.log`.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/a-live-change-is-committed-when-it-is-created --root .` passes.
- [x] 3.3 `openspec validate a-live-change-is-committed-when-it-is-created --strict` passes.
