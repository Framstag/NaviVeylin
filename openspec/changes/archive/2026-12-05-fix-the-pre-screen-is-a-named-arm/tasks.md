# Tasks — the pre-screen arm is a named arm, its body in the file its row names

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The arm

- [x] 1.1 `tools/loop/prescreen-arm.sh`: a functions-only engine file with a source guard, `pre_screen <log>` (the
      dry-run switch, the streamed call, the status handed back) and `pre_screen_verdict <status>` (the adoption, the
      base it re-reads, the escalation, the three verdict arms, the dry-run report), ending a run only through the
      entry's own `end_run`, `stop_run` and `escalate_prescreen_decisions`.
- [x] 1.2 Verify: `bash -n tools/loop/prescreen-arm.sh`, and `driver#theSourceOrderIsDeclared` green — the entry
      sources it after `child.sh` and `layout.tsv` declares that position (`evidence/cases-driver.log`).

## 2. The entry keeps its sites

- [x] 2.1 `tools/loop/run.sh`: the fourteen-line body leaves; the log path (`stage_dir` is the entry's own state, read
      again at `run.sh:1160`), both `progress pre-screen` sites and the `prescreen_status` pair stay, and the call and
      the verdict become `pre_screen "$prescreen_log" || prescreen_status=$?` and
      `pre_screen_verdict "$prescreen_status"`.
- [x] 2.2 Verify: `driver#theSourceOrderIsDeclared`'s `phases_sites` leg green — two `pre-screen` sites in the entry at
      orders 1 and 2, which is what the two rows name (`evidence/cases-driver.log`).

## 3. The declarations

- [x] 3.1 `tools/loop/layout.tsv`: a row for the new file (bound 99 = 79 lines plus the quarter, order 5, `owns` =
      `pre_screen pre_screen_verdict`, `kinds` = `-`). `tools/loop/phases.tsv`: the two `pre-screen` rows' `owner`
      becomes `prescreen-arm.sh`. `tools/loop/shared.tsv`: `pre_screen` and `pre_screen_verdict` added, `end_run` and
      `escalate_prescreen_decisions` added, and `adopt_finished_exclusions`, `dry_run`, `LOOP_DIR`, `loop_emit`,
      `LOOP_OK`, `loop_state`, `stop_run` extended with the arm as a reader.
- [x] 3.2 Verify: `driver#everyEngineScriptIsInTheTable` (the script has a row, the row's owner is a file the table
      carries), `driver#anOwnedFunctionIsInItsOwnersFile` (the row owns the two functions and no other file defines
      them), `driver#aKindIsEmittedOnlyByItsOwner` (the arm prints no kind, the entry keeps `pre-screen`),
      `driver#theSharedNamesAreDeclared` (the declaration equals the shared set in both directions) and
      `driver#noEngineFileExceedsItsBound` — all green in `evidence/cases-driver.log`.

## 4. The case and its record

- [x] 4.1 `prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible` in `tools/loop/tests/cases/prescreen.sh`, with its
      arm in `tools/loop/tests/loop-case-index.sh` and its `# files:` line naming the arm.
- [x] 4.2 Verify green: `evidence/cases-prescreen.log` — the run enters at the arm, the second site prints
      `finished (exit 3)`, no worktree and no child exist, the arm records its own end once, the queue holds no item and
      the base is the run's own.
- [x] 4.3 `tools/loop/tests/loop-mutations.sh` record `1184.1` (`prescreen-arm.sh`, the `3` arm of the verdict renamed):
      red under the mutation, green after the restore — `evidence/mutations.log`.

## 5. The pointers

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-pre-screen-is-a-named-arm --root .` — C5 on every
      `path:NN` this change cites, C6 on `LOOP-ROUTE: guidelines/Backlog.md §7` (`evidence/evidence-check.log`).
