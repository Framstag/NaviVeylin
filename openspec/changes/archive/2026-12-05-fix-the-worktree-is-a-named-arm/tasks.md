# Tasks — the worktree phase and the item's start are an arm, and the row names it

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The arm

- [x] 1.1 `tools/loop/worktree-arm.sh`: a functions-only engine file with a source guard, `worktree_phase` (the run's
      tree and branch, the loop-env source, the `worktree-started` event, the create's own exit) and
      `item_start_phase <issue>` (the landing refusal's reset, the memory floor, the unreadable item, the adoption,
      the branch's refusals, the kept patch, the pin, the item's own directories, and the label and state writes),
      returning `0` the item started, `1` the next candidate, `2` the run stops.
- [x] 1.2 Verify: `bash -n tools/loop/worktree-arm.sh`, and the arm's text against the region it replaces —
      `diff` of the two, comments and blanks aside, is empty (`evidence/arm-vs-region.log`).

## 2. The entry keeps its sites and its loop

- [x] 2.1 `tools/loop/run.sh`: sources the arm; `run.sh:761-769` becomes `worktree_phase` and
      `run.sh:972-1182` becomes `item_start_phase "$issue"` with the status read into `continue`/`break`; both
      `progress` sites stay. Both pointers name the base commit `fb1841cc`, the tree the two regions stood in.
- [x] 2.2 Verify: `driver#theSourceOrderIsDeclared` green — the `worktree` site is still the third in the entry —
      and `bash -n tools/loop/run.sh` (`evidence/cases-driver.log`).
- [x] 2.3 The edges: the ten `continue`/`break` the body carried become `return 2` (seven stops) and `return 1`
      (three next-candidate arms). Three of the seven stops were written inline
      (`*"base moved"*) … ; break`, the retry's own reason, and the start's first line), so the first pass read only
      the four that stood alone and left three `break`s in the arm — which bash answers with "break: nur in einer
      for-, while- oder until-Schleife sinnvoll" and runs on: `run#aRetriedStartStopsWithItsOwnReason` and
      `run#staleBaseStopsTheRunWithItsReason` were red on it, the second with two items in flight. Verify: the probe that shows bash does not carry `break` through a function call
      is in the design, and `worktree#theWorktreeAndTheItemStartAreTheArmsOwnBody` reads the arm's two functions
      against the entry's calls (`evidence/case-worktree-arm.log`).

## 3. The declarations

- [x] 3.1 `tools/loop/layout.tsv`: a row for the arm (bound 320 = its 256 lines plus the quarter, order 6, `owns` =
      `worktree_phase item_start_phase`, `kinds` = `-`). `tools/loop/phases.tsv`: the `worktree` row's `owner`
      becomes `worktree-arm.sh`. `tools/loop/shared.tsv`: `worktree_phase` added, and the arm added as a reader of
      every name the body reads — `branch`'s assigner moves with it.
- [x] 3.2 Verify: `driver#everyEngineScriptIsInTheTable`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#theSourceOrderIsDeclared`, `driver#theSharedNamesAreDeclared`, `driver#aNameAssignedTwiceIsRefused`,
      `driver#anUndeclaredReadIsRefused` (`evidence/cases-driver.log`).
- [x] 3.3 `tools/loop/tests/loop-mutations.sh`: the six records whose expression named a line of the region now
      name `worktree-arm.sh` (13.10, 13.11, 24.1, 32.1, 36.1, 100.1), 100.1's second expression follows the edge it
      mutates (`return 1` → `return 2`), and 1183.2's row pattern names the arm. Verify:
      `bash tools/loop/tests/loop-mutations.sh --check` (`evidence/mutations-check.log`).

## 4. The case

- [x] 4.1 `tools/loop/tests/cases/worktree.sh#theWorktreeAndTheItemStartAreTheArmsOwnBody`, dispatched from
      `tools/loop/tests/loop-case-index.sh`: the arm exists and holds the two functions, the entry sources it and
      enters it twice, `phases.tsv`'s `worktree` row names it, the arm takes no `continue` of its own and hands back
      `1` from its three next-candidate arms and `2` from its four stops, and the entry's site maps both back. Red on
      the base — the arm file is not there.
- [x] 4.2 Verify: the case green on the change (`evidence/case-worktree-arm.log`), red on the base
      (`evidence/red-on-head.log`: `git show <base>:tools/loop/worktree-arm.sh` fails, which is the case's first
      assertion), and the edge it guards noticed rather than promised (`evidence/revert-check.log`: the first
      `return 1` mutated to `return 2`, the case red for that reason, the file restored byte for byte and green
      again).

## 5. The pointers

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-worktree-is-a-named-arm --root .` — C5 on
      every `path:line` this change cites, C6 on `LOOP-ROUTE: guidelines/Backlog.md §7`
      (`evidence/evidence-check.log`).

## 6. The lift's edges, re-read

- [x] 6.1 `tools/loop/worktree-arm.sh` sources `child.sh`, which the region did not have to: the memory floor calls
      `host_free_mib` and `driver#aCallToALaterFilesFunctionFails` refuses a call to a function of a file the caller
      has not sourced, so the arm names it beside the three files the entry already sourced before the region ran
      (`evidence/cases-driver.log`).
- [x] 6.2 Verify: `driver#theSourceOrderIsDeclared`, `driver#aCallToALaterFilesFunctionFails` and
      `driver#noEngineFileExceedsItsBound` green with the four sources in the entry's own order, and the arm against
      the region it replaces differing only in the wrappers, the ten edges and that preamble
      (`evidence/arm-vs-region.log`).

## 7. The record

- [x] 7.1 `specs/agent-issue-loop/spec.md`: the `phases.tsv` requirement MODIFIED, carrying the arm's edges as
      values and the case named for it. The capability `agent-issue-loop` is already classified in
      `tools/feature-list/specs.json` (`build-tooling`, not user-visible), so this change owes no new row there.
- [x] 7.2 Archive: `openspec archive --yes`, the delta merged into `openspec/specs/agent-issue-loop/spec.md`.
- [ ] 7.3 The gate, once: `./tools/loop/gate.sh` is the run's own step after this change is archived, and its
      `LOOP-GATE:` line is the worker's report — no task here claims it.
