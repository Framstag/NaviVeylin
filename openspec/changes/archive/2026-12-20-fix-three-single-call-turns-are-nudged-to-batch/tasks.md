# Tasks — a chain of single-call turns gets a batch nudge in the request

No compiled file is touched: the delta is one extension, one adapter, one recorded key, one gate env row, one
guideline paragraph, one shipped-spec requirement and the shell cases that drive them. The structural checks of the
files edited stand in for a build, and the focused runs stand in for the suite (`guidelines/Build.md` §2).

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/repeat.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `repeat#aThirdSingleCallTurnAddsTheNudge`: a transcript of three single-call assistant turns carries the
      appended `[LOOP-BATCH-NUDGE: 3 single-call turns — batch independent reads/greps/sed into one turn]` line on
      two requests and records `LOOP-BATCH-NUDGE` once per firing; the session transcript stays unchanged; three
      two-call turns, a chain broken by a two-call turn, and the key `0` carry no nudge and no record line.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'repeat#aThirdSingleCallTurnAddsTheNudge'` fails on the
      base and passes after the fix; `driver#everyCaseDeclaresTheFilesItCanReach` passes with the case's `# files:`
      declaration.
- [x] 1.2 `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml` — keep the red run verbatim and its JUnit-shaped
      tally (`tests=1 failures=1`, the timestamp of the run) under this change's `evidence/`.

## 2. The nudge rule, its key and its route

- [x] 2.1 `tools/pi-trim-result.mjs` — add `recordedBatchNudgeTurns`, `singleCallStreak`, `batchNudgeNotice`,
      `batchNudgeRecordLine` and `batchNudgeMessages`; make the `context` hook apply the age rule when its key is
      positive and the nudge rule when `LOOP_BATCH_NUDGE_TURNS` is positive, over a copy of the messages, without
      touching the transcript.
      Verify: `repeat#aThirdSingleCallTurnAddsTheNudge` passes.
- [x] 2.2 `tools/pi-child-events.sh` — read `LOOP_BATCH_NUDGE_TURNS` from `tools/loop/loop.conf` with the age key's
      grammar and export it, `0` when absent or unreadable.
      Verify: the extended `adapter#theChildIsStartedWithTheResultBound` passes.
- [x] 2.3 `tools/loop/loop.conf` — record `LOOP_BATCH_NUDGE_TURNS=3` with the measurement from issue #1477 and the
      `0`/absent off arm.
      Verify: the adapter case reads the recorded value back and a configuration with the key deleted hands `0`.
- [x] 2.4 `tools/loop/gate.sh` — add `LOOP_BATCH_NUDGE_TURNS` to `item_session_vars`.
      Verify: `bash -n tools/loop/gate.sh` and the gate's env-clearing case `gate#aStepIsNotHandedTheItemsSession`.
- [x] 2.5 `guidelines/Backlog.recipes.md` — one paragraph in "What an item costs, and the bounds on it" after the
      age-rule paragraph stating the nudge rule,
      the `LOOP-BATCH-NUDGE` record line, the recorded key and guard `repeat#aThirdSingleCallTurnAddsTheNudge`.
      Verify: `tools/look.sh '1477' --path guidelines/Backlog.recipes.md` names the paragraph.

## 3. The falsification and the adapter guard

- [x] 3.1 `tools/loop/tests/cases/adapter.sh` — extend `adapter#theChildIsStartedWithTheResultBound` to record and
      assert `LOOP_BATCH_NUDGE_TURNS`: the child is handed the recorded value, and a configuration that deletes the
      key hands `0`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'adapter#theChildIsStartedWithTheResultBound'` passes.
- [x] 3.2 `tools/loop/tests/loop-mutations.sh` — add mutation `1477.1` on `tools/pi-trim-result.mjs` that disables the
      nudge threshold comparison, with `repeat#aThirdSingleCallTurnAddsTheNudge` as its guard.
      Verify: `bash tools/loop/tests/loop-mutations.sh 1477.1` reports the case RED, restores, and reports it green
      again — `evidence/mutation-1477-1.log`.

## 4. Evidence, structural checks and the archive

- [x] 4.1 Copy the red and green logs and XMLs and the mutation log into `evidence/`, then run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-three-single-call-turns-are-nudged-to-batch --root .`
      and fix what it reports.
- [x] 4.2 Run the structural checks the gate's plan selects for this delta (`bash -n` on the edited shell files,
      `node --check tools/pi-trim-result.mjs`, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh`, the bound
      case `driver#noEngineFileExceedsItsBound` if selected) and save their output under `evidence/`.
- [x] 4.3 Archive the change with `openspec archive --yes` so the delta merges into
      `openspec/specs/agent-issue-loop/spec.md` before the gate measures the tree.
