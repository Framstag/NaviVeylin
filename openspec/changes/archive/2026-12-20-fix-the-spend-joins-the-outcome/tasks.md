# Tasks — the spend joins the outcome

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7b for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/loop-spend-selftest.sh` — add `spend#theOutcomeJoinsTheFreshShare`,
      `spend#anItemsAttemptsAreItsRunRecords` and `spend#theLatestRunRecordAnswersTheItem` on a fixture of two items
      and three run records whose arithmetic is fixed.
      Verify: `bash tools/loop/tests/loop-spend-selftest.sh --case 'spend#theOutcomeJoinsTheFreshShare'` fails on
      the base with `KeyError: 'byOutcome'` and an empty `LOOP-SPEND-OUTCOME` row —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T05:22:59Z`).

## 2. The join

- [x] 2.1 `tools/loop-spend.py` — `record_outcome` and `read_outcomes` (`tools/loop-spend.py:247`): read
      `runs/*.json` and the live `run.json` beside `items/`, count one attempt per record carrying `issue` and
      `result`, and let the latest `at` answer `result` and `verdict`.
      Verify: `spend#anItemsAttemptsAreItsRunRecords` reads `done 2 1` and `spend#theLatestRunRecordAnswersTheItem`
      reads `500 done closed 501 blocked` — `evidence/after-change.log`, `evidence/after-change.xml`.
- [x] 2.2 `tools/loop-spend.py` — `read_items` joins `result`, `verdict`, `attempts` onto each row (`unknown`, `0`
      when no record names it); `measure` folds `by_outcome`; `--json` carries `byOutcome` and the per-item fields;
      `report` prints one `LOOP-SPEND-OUTCOME` line and one `Per outcome` row per result.
      Verify: `spend#theOutcomeJoinsTheFreshShare` reads `1 2 400 10000 4 | 1 1 100 10000 1 | 1 2 400 10000 4`, and
      the whole suite passes (`bash tools/loop/tests/loop-spend-selftest.sh`, 33 cases).

## 3. The falsification pass

- [x] 3.1 Mutate `tools/loop-spend.py` (`o['attempts'] += 1` → `+= 0`), confirm
      `spend#theOutcomeJoinsTheFreshShare` fails with `actual: 1 0 400 10000 4 | 1 0 100 10000 1 | 1 0 400 10000 4`,
      restore the file byte-for-byte, and re-run green.
      Verify: `evidence/mutation-1078-1.log`.

## 4. The study and the rule

- [x] 4.1 `docs/2026-12-20-fresh-share-quality-analysis.md` — quote the by-outcome table, the fresh-share
      coefficient against `done` (r = −0.002, n = 304), and the limits (item difficulty dominates the variance, the
      settings are confounded with the item mix, no arm was randomised).
      Verify: the figures are `evidence/archive-outcome.log` (`tools/loop-spend.py --quiet`) and
      `evidence/fresh-share-coefficient.log` (`evidence/fresh-share-coefficient.py` over `--json`).
- [x] 4.2 `guidelines/Backlog.recipes.md` section 7b — add the paragraph that owns the join and the study's verdict;
      `guidelines/Build.md` and `.pi/skills/loop-spend/SKILL.md` name the outcome join in their `loop-spend` rows.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass — `evidence/structural-checks.log`.

## 5. Completion before the gate

- [x] 5.1 Copy the evidence into `evidence/`, run `bash tools/loop/evidence-check.sh
      openspec/changes/fix-the-spend-joins-the-outcome --root .` and archive the change with its delta.
      Verify: `evidence/evidence-check.log` PASS and `openspec/changes/archive/2026-12-20-fix-the-spend-joins-the-outcome`.
- [x] 5.2 Run the project's gate once from the change root (`./tools/loop/gate.sh`) and quote its tally.
      Verify: `evidence/gate.log` carries the `LOOP-GATE:` line.
