# Tasks — The rebase pass's fetched ref is not a previous attempt

- [x] 1.1 Add the red case `run#theBranchTheRebaseFetchedIsNotAPreviousAttempt` to
  `tools/loop/tests/cases/run-9.sh` and its arm to `tools/loop/tests/loop-case-index.sh`; verify it fails on HEAD with
  `the boundary rebase left the fetched ref fix/issue-21-an-attempt behind` (`evidence/red-on-HEAD.log`).
- [x] 1.2 In `tools/loop/leftovers.sh`, make `drop_fetched` drop only the ref the fetch created and call it on every
  arm after the push or conflict; verify `run#theBranchTheRebaseFetchedIsNotAPreviousAttempt` and
  `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` pass.
- [x] 1.3 Add mutation records `1545.1` and `1545.2` to `tools/loop/tests/loop-mutations.sh`; verify both go red for
  their named case and green on restore.
- [x] 1.4 Update `guidelines/Backlog.recipes.md` section 7d with the fetched-ref rule and both case names.
- [x] 2.1 Revert-check `1545.1`: `run#theBranchTheRebaseFetchedIsNotAPreviousAttempt` fails on the mutated drop and
  passes on restore — `evidence/mutations-1545.log`.
- [x] 2.2 Revert-check `1545.2`: `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` fails when the
  pre-existing-ref guard is removed and passes on restore — `evidence/mutations-1545.log`.
- [x] 2.3 The focused case passes after the change — `evidence/after-change.log`, `evidence/after-change.xml`
  (tests="1" failures="0").
- [x] 3.1 Run the structural checks `tools/loop/gate.sh --plan --base 2a708e9ab2a93cdeeef009e12949ec8b382c9ca2`
  selects — `evidence/structural-checks.log`.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-fetched-ref-is-not-a-previous-attempt --root .`
  passes.
- [x] 3.3 `openspec validate fix-a-fetched-ref-is-not-a-previous-attempt --strict` passes.
- [x] 3.4 Raise the `tools/loop/layout.tsv` bounds the change's own lines exceeded (`tests/loop-case-index.sh`
  851→852, `tests/cases/run-9.sh` 722→740) and verify `driver#noEngineFileExceedsItsBound` passes.
