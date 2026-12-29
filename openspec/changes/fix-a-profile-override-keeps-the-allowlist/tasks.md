# Tasks — #1814, a profile override layers its keys over the project profile

## 1. The red case

- [x] 1.1 Add `close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist` to
      `tools/issues/tests/issue-tooling-cases.sh`: a profile naming only `baseBranch` closes under the default
      allowlist and roles, while a profile naming `allowedAuthors` that omits the login refuses and writes
      nothing. Verification: on the base commit the case fails with
      `author-not-allowlisted: Framstag` (XML `tests="1" failures="1"`, 2026-12-29T20:40:11Z,
      `evidence/red-on-HEAD.xml`).

## 2. The profile resolution

- [x] 2.1 In `tools/issues/lib.sh:151-206`, resolve `--profile` through `issues_layer_profile`, which lays the
      override's top-level keys over `<root>/tools/tooling.json` with `jq -s '.[0] + .[1]'` and caches the
      result by both files' content. Verification:
      `bash tools/issues/tests/issue-tooling-selftest.sh --case 'close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist'`
      passes and `close#refusesAProfileThatNamesNoSettledState` still refuses (XML `tests="1" failures="0"`,
      2026-12-29T20:42:12Z, `evidence/after-change.xml`).
- [x] 2.2 State the override rule in `guidelines/BacklogTooling.md` §10 beside the profile boundary.
      Verification: `bash tools/check-doc-values.sh` and `bash tools/check-rule-routes.sh` pass.

## 3. Verification

- [x] 3.1 Run the gate's structural checks for this delta and the issue-tooling self-test. Verification:
      `evidence/structural-checks.log` and the gate tally.
- [x] 3.2 Copy every cited result into the change's `evidence/` directory and the item's evidence directory,
      and run `bash tools/loop/evidence-check.sh <change> --root .`. Verification: evidence-check reports no
      FAIL.

LOOP-ROUTE: guidelines/BacklogTooling.md §10
