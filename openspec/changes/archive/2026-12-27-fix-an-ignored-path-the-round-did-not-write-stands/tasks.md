# Tasks — a gitignored path the round did not write stands

Reference: `proposal.md` for the evidence and the surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7a for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#anIgnoredPathTheRoundDidNotWriteStands`: a probe hands `restore_project_difference` the two readings
      alone, the after reading naming a gitignored `ignored/ops.txt`, and asserts the file stands and is not named
      under `LOOP-OUTSIDE-WRITE-RESTORED:`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#anIgnoredPathTheRoundDidNotWriteStands'` fails on
      the base with `a gitignored path the round did not write is left standing: expected 'the operator own file',
      got ''` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`,
      `2026-12-27T04:46:40Z`).

## 2. The restore

- [x] 2.1 `tools/loop/leftovers.sh` — the untracked arm leaves a path `git check-ignore` names as ignored standing.
      Verify: the new case is green (`evidence/green-on-change.log`).
- [x] 2.2 `tools/loop/layout.tsv` — the `leftovers.sh` bound raised from 929 to 935.
      Verify: `driver#noEngineFileExceedsItsBound` is green.

## 3. The existing case

- [x] 3.1 `tools/loop/tests/cases/run-3.sh` — `run#childWriteOutsideTheWorktreeIsNoted` unchanged; the guard does
      not meet its ignored write, which is in neither reading.
      Verify: the case is green (`evidence/focused-cases.log`).

## 4. The mutation record

- [x] 4.1 `tools/loop/tests/loop-mutations.sh` — record `1496.3` replaces the guard with `if false; then`, so the
      named case reddens alone.
      Verify: `tools/loop/tests/loop-mutations.sh --only 1496.3` red then green
      (`evidence/mutation-1496.3.log`), and `--check` green (`evidence/mutations-check.log`).

## 5. The rule text and the delta

- [x] 5.1 `guidelines/Backlog.recipes.md` section 7a — one sentence: an ignored path the round did not write is the
      operator's and stands; the round's own gitignored write is carried by its kept patch.
- [x] 5.2 `openspec/changes/fix-an-ignored-path-the-round-did-not-write-stands/specs/agent-issue-loop/spec.md` —
      the requirement clause and the scenario.
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-todo-references.sh` green.

## 6. Evidence and archive

- [x] 6.1 Copy the logs and XMLs this change cites into `evidence/` and into `.pi/issue-loop/items/1496`; run
      `bash tools/loop/evidence-check.sh <change dir> --root .`; archive the change.
