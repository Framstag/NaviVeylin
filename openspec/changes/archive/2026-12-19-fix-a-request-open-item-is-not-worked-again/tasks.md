# Tasks — a waiting request is recorded and re-read, not worked again

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/land.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `land#aRequestOpenItemIsNotWorkedAgain`: a request whose required check is still running leaves the item's
      in-progress mark and branch in place, records `landed: request-open` with the request's number, and the
      pre-screen offers the waiting request instead of queueing the item for a child again.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'land#aRequestOpenItemIsNotWorkedAgain'` fails on the
      base with `a waiting request keeps the item's in-progress mark — the closure writes no label transition:
      expected '0', got '1'` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`,
      `2026-12-19T14:47:22Z`).

## 2. The record and the pre-screen

- [x] 2.1 `tools/loop/close-arm.sh` — `close_write_closure` sets `closure` to `skipped` when the pending landing is
      `request-open`, writing no close label transition while the `done` record still carries the request's number.
      Verify: the case's close-arm probe reads `labels` absent, no `release-branch`, and
      `--landing-state request-open --landing-request 9077` in the record.
- [x] 2.2 `tools/loop/prescreen.sh` and `tools/loop/state-queue.sh` — the pre-screen reads the run's
      `.items[].landed.state == "request-open"` record, gives the item the verdict `request-open` with its request
      number, and the exclusion carries `request`.
      Verify: the case reads the `request-open` verdict, request `9077`, the eligible item still queued, and
      `9077` on the exclusion — `evidence/after-change.log`, `evidence/after-change.xml` (`XML tests=1 failures=0`,
      `2026-12-19T14:47:39Z`).
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — record 1485.1 mutates the pre-screen's verdict line so the named
      case must notice.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1485.1` red then green —
      `evidence/mutation-1485-1.log`.

## 3. Documents and evidence

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7d states the rule; `tools/loop/layout.tsv` restates the bounds of
      the grown engine and case files.
- [x] 3.2 No compiled file changes: the structural checks selected by the gate's plan and the shell suite stand in
      for the build gate; `bash tools/loop/evidence-check.sh openspec/changes/fix-a-request-open-item-is-not-worked-again --root .` passes — `evidence/evidence-check.log`.
