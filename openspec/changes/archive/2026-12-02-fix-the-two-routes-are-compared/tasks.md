# Tasks — the two routes are compared

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## 1. The reviewer states its set

- [x] 1.1 `tools/loop/prompts/reviewer.md` step 7 states the rule: one `LOOP-ROUTE: <doc> §<id>` line per derived
      section, on its own line, above `LOOP-BLOCKING:`; a section read beyond the derived set is one of those lines
      too, and a set not derived prints nothing.
- [x] 1.2 The report block at the end of the same file carries the line above `LOOP-BLOCKING:`.
- [x] 1.3 Verify: `tools/look.sh 'LOOP-ROUTE' --path tools/loop/prompts/reviewer.md` names both sites.

## 2. The comparison

- [x] 2.1 `tools/loop/lib.sh`: `loop_route_lines_file` (the anchored line reader over a file), `loop_route_pairs`
      (both answers as `<doc> §<id>`, sorted unique) and `loop_route_divergence` (`""`, or `worker §2 · reviewer §4`).
- [x] 2.2 `tools/loop/run.sh` takes the comparison at the one place the round's answer is complete, and hands it to
      the record on every `state.sh done` arm.
- [x] 2.3 `tools/loop/state.sh` records it as `metrics.routeDivergence` (`--route-divergence`, null when empty) and
      prints it in the item's row of the per-item table, beside the verdict.
- [x] 2.4 Verify: `bash -n tools/loop/lib.sh tools/loop/run.sh tools/loop/state.sh`.

## 3. The case, red first

- [x] 3.1 `run#aDivergentRouteIsPrintedBesideTheVerdict` in `tools/loop/tests/cases/run-8.sh`: the comparison names both
      sets; a reviewer that derived fewer sections than the worker named is a divergence; a report that states no route
      is compared with nothing and prints nothing; a divergent item still closes and its row carries
      `worker §22 · reviewer §100`; an item whose two answers agree prints no route line.
- [x] 3.2 Register it in `loop_shell_cases` (`tools/loop/tests/cases/run-8.sh`) and add its dispatch arm to
      `tools/loop/tests/loop-case-index.sh`.
- [x] 3.3 Verify red on the base: `LOOP_ENGINE=<the base commit's tools/loop> bash tools/loop/tests/loop-selftest.sh
      --case run#aDivergentRouteIsPrintedBesideTheVerdict` — `FAIL`, `evidence/red-on-head.log` (a shell case, so
      that log is its own record: `loop-selftest: 1 of 1 cases failed`, no JUnit XML).
- [x] 3.4 Verify green: the same call in this tree — `PASS`, `evidence/cases-1.log`.

## 4. The change

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-two-routes-are-compared --root .` — nothing it
      reports, `evidence/evidence-check.log`; `evidence-check: PASS` (C1–C6).
- [x] 4.2 Classify this change's own delta in `tools/feature-list/specs.json`: no row owed — the delta merges into
      `agent-issue-loop`, whose row already stands (`area: build-tooling`, `userVisible: false`, no surface).
- [x] 4.3 Archive the change with the delta it merges: `openspec archive --yes`, archived as
      `2026-12-02-fix-the-two-routes-are-compared` (`+ 1` requirement, `~ 0`, `- 0`).
- [ ] 4.4 Run the gate once, `evidence/gate.log`, and quote its `LOOP-GATE:` line — **not run**: the first start was
      ended with the shell that started it, the second refused on that first start's own lock and the third with
      `LOOP-GATE-REFUSED: 2 full runs of this gate were already started in this child (LOOP_GATE_RUNS_MAX=2)`.
