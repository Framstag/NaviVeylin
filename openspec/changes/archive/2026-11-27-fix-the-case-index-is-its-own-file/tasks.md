# Tasks — the case index is its own file

- [x] 1. The red case first: `driver#theCaseIndexIsItsOwnFile` in `tools/loop/tests/loop-cases.sh:25186` — one row in
      the declared set, one arm in the dispatcher, and a body that holds the move (index file present, both regions in it
      exactly once, neither at the cases file's top level, one source line, the set's first and last row, the
      dispatcher's first and last arm, the core-files token, the layout row and its bound). Run against a tree that
      carries the base cases file and no index it fails at its first assertion — `the case index does not exist
      (…/tests/loop-case-index.sh): the declared set and the arm table are still in the cases file`, exit 1,
      `FAIL driver#theCaseIndexIsItsOwnFile`, 1 of 1 cases failed (`evidence/red-on-the-base-cases-file.log`; the case
      lives in the cases file, so that tree is assembled in `.b1108/` — the cases file with the index's own two regions
      appended back at its top level, the index deleted, and the harness's `LOOP_ENGINE` override pointed at it, which
      is the way `tools/loop/tests/loop-mutations.sh` drives a copy too) — and on this tree it passes
      (`evidence/green-on-the-change.log`).

- [x] 2. The move: `tools/loop/tests/loop-case-index.sh`, 1 185 lines, 85 215 bytes — an 8-line header plus the two
      regions taken from the base cases file byte for byte, `LOOP_SHELL_CASES=(` at `tools/loop/tests/loop-case-index.sh:9`
      to `)` at `tools/loop/tests/loop-case-index.sh:585`, the dispatcher's comment at
      `tools/loop/tests/loop-case-index.sh:588` and `loop_run_shell_case()` at `tools/loop/tests/loop-case-index.sh:590`
      through its closing `}` at `tools/loop/tests/loop-case-index.sh:1185` — and
      `. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"` at `tools/loop/tests/loop-cases.sh:36`, the cases file keeping its
      header, `loop_shell_cases()`, `loop_case_core_files()`, the helpers and the 24 000-odd lines of case bodies.
      Verified by task 1's case green (`evidence/green-on-the-change.log`), by the base and change `--list` diffed to one
      inserted line — 588 rows on the base, 589 here, `driver#theCaseIndexIsItsOwnFile` straight after
      `driver#aSecondCasesFileIsVisibleToBothStartUpReaders` and before the rows the core appends at run time
      (`evidence/list-589-cases.txt`, `evidence/list-vs-base.diff`) — and by all 51 `driver#*` cases green, the
      registration guard among them (`loop-selftest: driver 51 cases … all 51 cases passed`, `evidence/green-driver-group.log`).

- [x] 3. The two rules the move owes: `tools/loop/tests/loop-case-index.sh` added to `loop_case_core_files`
      (`tools/loop/tests/loop-cases.sh:52`), so a delta to the index owes the whole suite; and one row in
      `tools/loop/layout.tsv:35` — `tests/loop-case-index.sh`, bound 1 482, the file's 1 185 lines plus the quarter the
      table's own header states. Verified by `driver#everyEngineScriptIsInTheTable`, `driver#noEngineFileExceedsItsBound`,
      `driver#theSourceOrderIsDeclared` and `driver#anOwnedFunctionIsInItsOwnersFile`, green in the same 51-case run.

- [x] 4. The guideline paragraph: `guidelines/Backlog.recipes.md:1230` states that the declared set and the arm table are
      the index's, that the registration guard reads the arms from both files, and that a delta to the index owes the
      whole suite because `loop_case_core_files` names it and `tools/loop/layout.tsv` bounds it. Verified by
      `bash tools/look.sh "the index's"` naming that paragraph once.

- [x] 5. The revert-check, two mutations, each red for its own reason and each restored byte for byte: a second arm
      table put back at the cases file's top level (`'state#initAndShowRoundTrips') fn=case_state_initAndShowRoundTrips ;;`
      inside an uncalled function) returns task 1's case to red at `and holds no arm table of its own: a second table is
      the read this move ended: expected '0', got '1'`; the layout row removed returns it to red at
      `tools/loop/layout.tsv carries no row for the index: …`. Both are the harness's own records, so the pass is re-taken
      by any reader and not only by this run's log: `1108.1` (a second arm table put back at the cases file's top level,
      mutating `tools/loop/tests/loop-cases.sh`) and `1108.2` (the index's layout row removed, mutating
      `tools/loop/layout.tsv`) in `tools/loop/tests/loop-mutations.sh`.
      `bash tools/loop/tests/loop-mutations.sh --only '1108.1 1108.2'` prints `RED 1108.1` at `and holds no arm table of
      its own: a second table is the read this move ended: expected '0', got '1'`, `RED 1108.2` at `tools/loop/layout.tsv
      carries no row for the index`, `restore … green again` for each, and
      `red-when-mutated: 2 · not-noticed: 0 · restore-failures: 0` (`evidence/mutations-1108.log`); the whole record set
      still applies — `loop-mutations: all 477 cases passed` (`evidence/mutations-check.log`).

- [x] 6. The mechanical pointer check and the tree's own consistency: `openspec validate agent-issue-loop --type spec`
      adds no warning (71 before the change, 71 after), `bash tools/check-openspec-hygiene.sh` reports every open change
      naming its issue, and `tools/loop/evidence-check.sh` reads this change's pointers.

- [x] 7. The gate: `bash tools/loop/gate.sh --base 5a3afc6d` in this tree, once, after the archive — 23 steps, one
      failing (`evidence/gate.log`, the run's own record; its verdict line names the step, its counts are that file's).
      The one failure is the base's, not the delta's: `tools/gate-attribute.sh` names it `usage#noUnguardedValueFlagRemains`
      at the `--from-git` step, whose XML carries `tests="589" failures="1"`
      (`evidence/gate-loop-selftest-from-git.xml`), and
      the same case fails alone in the main worktree at `5a3afc6d` on the same three unguarded flags —
      `tools/route-hints.sh:50`, `tools/route-hints.sh:52`, `tools/route-steps.sh:97`, none of them in this change's
      delta (`evidence/gate-attribution.log`). Every other step is green, this one included on 588 of the 589 cases it
      selected.
