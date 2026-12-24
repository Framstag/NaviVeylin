# Tasks — A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently

## 1. The work

- [x] 1.1 The change the item #1463 names is implemented as its body states it: `tools/loop/run.sh`'s pre-flight
      step 4c compares the base branch with `refs/remotes/origin/<base>` and refuses a base ahead of it at exit 5,
      printing the unpublished commits and `git push origin <base>`; the event rows live in
      `tools/loop/events.tsv` and the bounds in `tools/loop/layout.tsv`.
      Verify: `bash -n tools/loop/run.sh`; the case below is green after the change.
- [x] 1.2 The cases below are added and red before 1.1.
      Verify: `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml` (XML `tests="1" failures="1"`,
      `2026-12-23T04:54:53Z` on the rebased base `c61b1914`); `evidence/after-change.log` and
      `evidence/after-change.xml` (`tests="1" failures="0"`).

## 2. The cases

- [x] 2.1 `run#theBaseAheadOfItsRemoteIsRefused` — added to `tools/loop/tests/cases/run-9.sh` and its dispatcher
      arm to `tools/loop/tests/loop-case-index.sh`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#theBaseAheadOfItsRemoteIsRefused'` passes.
- [x] 2.2 Revert-check: one mutation each, the named case fails, restore, forced green.
      Verify: mutation record 1463.1 in `tools/loop/tests/loop-mutations.sh`, `evidence/mutation-1463-1.log`
      (red when mutated, restored green, not-noticed 0, restore-failures 0).

## 3. Documents and evidence

- [x] 3.1 The guideline that owns the rule states it: `guidelines/Backlog.recipes.md` section 7d carries the
      paragraph beside the other pre-flight refusals.
      Verify: `bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`.
- [x] 3.2 `openspec validate the-base-ahead-of-its-remote-is-refused --strict` passes.
      Verify: `Change 'the-base-ahead-of-its-remote-is-refused' is valid`.
