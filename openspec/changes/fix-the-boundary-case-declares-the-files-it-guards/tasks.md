# Tasks — the boundary case declares the state files it guards

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/driver.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `driver#theBoundaryCaseDeclaresTheFilesItGuards`: it reads `loop-selftest.sh --case-files` and asserts
      `run#theStartNamesTheBoundaryThatOfferedIt` declares `tools/loop/state-item.sh`, `tools/loop/state-queue.sh`
      and `tools/loop/state-run.sh`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#theBoundaryCaseDeclaresTheFilesItGuards'` fails
      on base with `the boundary case must declare tools/loop/state-item.sh, which its change grew: got
      tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T08:20:16Z`).

## 2. The stale declaration

- [x] 2.1 `tools/loop/tests/cases/run-9.sh:580` — the `# files:` declaration of
      `run#theStartNamesTheBoundaryThatOfferedIt` names the state family it reaches (`tools/loop/state.sh`,
      `tools/loop/state-common.sh`, `tools/loop/state-item.sh`, `tools/loop/state-queue.sh`,
      `tools/loop/state-readers.sh`, `tools/loop/state-run.sh`) alongside `tools/pi-child-events.sh` and
      `tools/tooling.json`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#theBoundaryCaseDeclaresTheFilesItGuards'` passes
      (`evidence/after-change.log`, `evidence/after-change.xml`, `tests=1 failures=0`, `2026-12-20T08:20:42Z`), and
      `bash tools/loop/tests/loop-selftest.sh --files tools/loop/state-queue.sh --list` lists the boundary case.

## 3. Structure

- [x] 3.1 `bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'` passes.
      Verify: PASS printed by the case.
