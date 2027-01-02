# Tasks — a merged standing request closes its item at the boundary

No compiled file is touched: the delta is one loop engine script, two layout bounds, two mutation rows, two test
files, one guideline paragraph and this change. The structural checks of the files edited stand in for a build, and
the focused loop cases stand in for the suite.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/land.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `land#aMergedRequestClosesItsItem`: a throwaway project whose origin carries a commit made outside the loop
      and whose stub forge answers a merged request for an open item plus a merely open request, another author's
      request, a merged request whose branch names no item, and a merged request whose commit is not on the base;
      after `land_clean_requests` the merged request's
      open item is closed with `--landed <merge commit>` and the merge commit in the evidence, the base advances to
      it, `landing-merged` is recorded, and the other requests close nothing. Register the name in the case list and
      dispatch table.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'land#aMergedRequestClosesItsItem'` fails on the base
      (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`, 2026-12-25T05:20:34Z).
- [x] 1.2 `tools/loop/layout.tsv` — raise the `tests/cases/land.sh` row to 755 and the `close-arm.sh` row to 599
      with their reasons; keep the `tests/loop-case-index.sh` row at its base bound of 1123, which still covers the
      file's 913 lines.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` passes.

## 2. The fix

- [x] 2.1 `tools/loop/close-arm.sh` — in `land_clean_requests`, read the owner's `MERGED` requests, require the
      item open and the merge commit an ancestor of the fetched base, fast-forward the main worktree to that base,
      update the recorded base, close the item through `loop_labels close` with the merge commit as `--landed` and
      evidence, and record `loop_state step A --name landing-merged`.
      Verify: `land#aMergedRequestClosesItsItem` passes and the neighbour cases of group `land` and `leftovers`
      pass.
- [x] 2.2 `guidelines/Backlog.recipes.md`, section "Refusals, records and the landing" — state the boundary rule and its guard
      `land#aMergedRequestClosesItsItem`.
      Verify: `tools/check-doc-routes.sh` and `tools/loop/evidence-check.sh <this change> --root .`.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — add mutation `1551.1` removing the merged-request block and
      mutation `1551.2` letting a request number stand in for an item number, then run both revert-checks.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1551.1` and `--only 1551.2` each print the case red
      when mutated and green after the restore.

## 3. Evidence, classification and gate

- [x] 3.1 Structural checks the gate's plan names for the diff pass; `openspec validate
      fix-a-merged-request-closes-its-item --strict` passes.
- [x] 3.2 Copy the cited logs/XML into `evidence/`, confirm the new requirement's `agent-issue-loop`
      capability is classified in `tools/feature-list/specs.json` (no new entry needed), run
      `tools/loop/evidence-check.sh` clean, archive the change, and run
      `./tools/loop/gate.sh` once.
