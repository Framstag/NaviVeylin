# Tasks

## 1. The red case, before the fix

- [x] 1.1 `tools/issues/tests/issue-tooling-cases.sh` — add
      `close#aLandingClaimTheRemoteDoesNotCarryIsRefused`: a throwaway repository with a bare remote, a published
      base, and one commit on the local base alone; a closure naming that commit must exit 3 with `not-on-base`
      naming `origin/main` and write nothing, and the same call on the published commit must close.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case close#aLandingClaimTheRemoteDoesNotCarryIsRefused`
      failed on the base with `expected '3', got '0'` — `evidence/red-on-HEAD.xml` (2026-12-29T15:05:30Z, tests=2
      failures=2), which also records the loop's case under the name it carried then
      (`labels#closeRefusesACommitTheBaseDoesNotCarry`, now `labels#aCommitOnlyTheLocalBaseCarriesIsRefused`).

## 2. The tooling's closure reads the remote's base

- [x] 2.1 `tools/issues/close.sh` — resolve the base as `origin/<baseBranch>` where `refs/remotes/origin/<baseBranch>`
      resolves and as the local branch otherwise; read the commit against that ref, name it in the refusal, and ask for
      a push where the ref is the remote's.
      Verify: `close#aLandingClaimTheRemoteDoesNotCarryIsRefused` and `close#refusesAClosureTheBaseDoesNotCarry`
      both pass (`evidence/focused-cases.log`).

## 3. The loop's own closure reads the same ref

- [x] 3.1 `tools/loop/lib.sh` — add `loop_landed_base_ref` (the one resolution of the ref) and read it in
      `loop_landed_on_base`; `tools/loop/labels.sh` — name that ref in its refusal, so a refused closure still writes
      nothing. `tools/loop/layout.tsv` — raise `lib.sh` and `tests/cases/labels.sh` to their new sizes with the reason;
      `tools/loop/shared.tsv` — declare `loop_landed_base_ref` and drop `labels.sh` from `loop_base_ref`'s readers.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#theSharedNamesAreDeclared`,
      `driver#anOwnedFunctionIsInItsOwnersFile` and `driver#anUndeclaredReadIsRefused` pass.

- [x] 3.2 `tools/loop/tests/cases/labels.sh`, `tools/loop/tests/loop-case-index.sh` — add
      `labels#aCommitOnlyTheLocalBaseCarriesIsRefused`: `refs/remotes/origin/main` at the base, one commit on the local
      base alone, a `close --landed` on it exits 3 naming `origin/main` and writes nothing, and the published commit
      closes.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'labels#aCommitOnlyTheLocalBaseCarriesIsRefused'` passes,
      and `labels#closeRefusesACommitTheBaseDoesNotCarry` still passes.

## 4. The deltas

- [x] 4.1 `specs/issue-backlog/spec.md` — the MODIFIED requirement states the ref, with the new scenario
      (`close#aLandingClaimTheRemoteDoesNotCarryIsRefused`) beside the one it keeps.
- [x] 4.2 `specs/agent-issue-loop/spec.md` — the loop's MODIFIED requirement states the same ref, with the new scenario
      (`labels#aCommitOnlyTheLocalBaseCarriesIsRefused`).

## 5. The structural checks the gate's plan names

- [x] 5.1 `driver#everyCaseDeclaresTheFilesItCanReach`, `bash tools/check-gate-coverage.sh`,
      `bash tools/loop/tests/loop-mutations.sh --check`, `bash tools/issues/check-metadata.sh`,
      `bash tools/check-portability.sh`, `bash tools/check-case-names.sh`, `bash tools/check-doc-routes.sh`,
      `bash tools/check-rule-routes.sh` — all green before the gate (`evidence/structural-checks.log`).

- [x] 5.2 `guidelines/Backlog.recipes.md` — the `LOOP_CHILD_TURNS_MAX_WORKER_TAIL` row states 120, the bound
      `tools/loop/loop.conf:298` records, with the raise's own reason. This is the base's red (`599ef7ac6` left the
      prose at 65) and the gate counts it: `tools/check-doc-values.sh` and
      `tools/tests/check-doc-values-selftest.sh` are both green now (`evidence/structural-checks.log`).

## 6. The gate

- [x] 6.1 The project's gate, once, over the archived change; its tally is copied into `evidence/gate.log` and quoted
      in the report.
