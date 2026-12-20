# Tasks — a conflicting owner's request is rebased from the forge head and its declaration conflict resolved in the worktree

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red cases, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — rewrite
      `run#aConflictingStandingRequestIsRebasedAtTheBoundary` so the local standing branch carries a rewrite the
      remote never received and the boundary publishes the forge's rebased head without it; add
      `run#aDeclarationConflictIsRebasedInTheWorktree` where both sides changed `tools/loop/layout.tsv` and appended
      a requirement to `openspec/specs/demo/spec.md`, asserting the resolved branch carries no markers and the
      caller's tree is unchanged.
      Verify: both cases fail on base `a70155fe34a5e662e8f0f97ed83f5265d6f802fc` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=2 failures=2`, `2026-12-20T16:55:07Z`).
- [x] 1.2 `tools/loop/tests/loop-mutations.sh` — record `1490.1` (the forge-head fetch is disabled and the local
      rewrite reaches the remote), `1490.2` (the declaration rule writes to the caller's tree and the branch keeps
      the markers), and update the `1497.1` pattern for the new `rebase_onto_base … forge` call.
      Verify: `bash tools/loop/tests/loop-mutations.sh --check` passes; `--only 1490.1`, `--only 1490.2` and
      `--only 1497.1` each print `red-when-mutated: 1 · not-noticed: 0 · restore-failures: 0` —
      `evidence/mutation-1490-1.log`, `evidence/mutation-1490-2.log`, `evidence/mutation-1497-1.log`.

## 2. The fixes

- [x] 2.1 `tools/loop/worktree.sh` — `rebase-onto` accepts a `forge` source that fetches the remote branch head and
      resets the local branch to it before rebasing; `resolve_declaration_conflicts` writes its merged file to
      `$worktree/$f` instead of `$f`.
      Verify: both new cases pass — `evidence/after-change.log`, `evidence/after-change.xml`
      (`XML tests=2 failures=0`, `2026-12-20T16:55:29Z`).
- [x] 2.2 `tools/loop/leftovers.sh`, `tools/loop/prescreen.sh`, `tools/loop/prescreen-arm.sh` —
      `rebase_conflicting_requests` passes the `forge` source to `rebase_onto_base`, which publishes the rebased
      head through `push_branch` only when the run publishes, the flag reaches the pre-screen child as
      `LOOP_PUSH`, and `open_pull_request` still rebases the item's own local branch.
      Verify: `evidence/focused-cases.log` — the boundary, declaration, pre-screen boundary, stale-evidence,
      publication and no-push cases pass.

## 3. The rule's text, the file bounds and the evidence

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7d — state the forge-head source, the publish on the run's flag,
      the declaration rule's worktree target and the guard/mutation ids; the spec delta
      `specs/agent-issue-loop/spec.md` carries the two requirements and their scenarios.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-change-of-the-owner-s-is-in-conflict --root .`
      passes.
- [x] 3.2 `tools/loop/layout.tsv` — raise `worktree.sh` to 1559, `leftovers.sh` to 779, `prescreen.sh` to 982,
      `tests/loop-case-index.sh` to 837 and `tests/cases/run-9.sh` to 741, matching the new line counts.
      Verify: `driver#noEngineFileExceedsItsBound` and `driver#everyCaseDeclaresTheFilesItCanReach` pass;
      `evidence/structural-checks.log` carries the checks and `evidence/surface.log` the census.
