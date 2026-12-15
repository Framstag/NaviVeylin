# Tasks — a step's unnamed red is paired by its line

- [x] 1.1 Write `gate#aStepsUnnamedRedIsPairedByItsLine` in `tools/loop/tests/cases/gate.sh` and record its red on HEAD:
      a stand-in suite prints one line and exits 1, the base is measured, the same step then fails with a different
      line (must stay red) and with the base's own line (must be subtracted) — red log in
      `.pi/issue-loop/items/1391/red-on-head.log` (spec: `agent-issue-loop` — "An unnamed red is paired by the line it
      failed on").
- [x] 1.2 Add `first_error_line` and `base_red_line_of` to `tools/loop/gate.sh`, `run.baseRedLine` to
      `tools/loop/state.sh base-red-step`, and the one loader `base_red_load` at both sites that read the record; the
      cache keeps `cases` and `lines` apart so a cache written before this change is not read as one with lines
      (design D1, D2).
- [x] 1.3 Keep the red when the lines differ or the record holds none, and name the refusal
      `LOOP-GATE-BASERED-UNNAMED:<step>`; verify the case's two halves are green
      (`.pi/issue-loop/items/1391/green-unnamed-red.log`).
- [x] 1.4 Add mutation `1391.1` to `tools/loop/tests/loop-mutations.sh` — the comparison turned into `if true` must
      redden the same case — and record the run (`.pi/issue-loop/items/1391/mutation-1391.0.log`).
- [x] 1.5 Move the four rows the delta grows in `tools/loop/layout.tsv` (`gate.sh` 1074 → 1104, `state.sh` 1759 → 1764,
      `tests/cases/gate.sh` 2276 → 2352, `tests/loop-case-index.sh` 801 → 802), each with its reason, and verify
      `driver#noEngineFileExceedsItsBound` and `driver#anOwnedFunctionIsInItsOwnersFile` are green.
- [x] 1.6 State the pair and the refusal in `guidelines/BuildEvidence.md` §4d, and add the requirement to
      `openspec/specs/agent-issue-loop/spec.md` with its scenario naming the case; correct the `AGENTS.md` routing row
      that states the `BuildEvidence.md` section range from 1.7–6.5 kB to the 1.7–6.7 kB the checker measures after this
      delta.
- [x] 2.1 Run the whole loop suite once, by hand, and record its tally with the timestamp — the gate's own selection
      (689 of 689 cases) cannot finish inside its 3 000 s step bound on this tree, which is what makes this landing a
      hand pass (design Verification). **Outcome: attempted, not finished** — 67 minutes on 2026-12-15, no summary, no
      failing case, ended by hand; recorded in `evidence/whole-suite.md` with the two affected groups run whole in its
      place (`gate` 49/49, `driver` 80/80).
- [ ] 2.2 Run `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh` and `tools/check-openspec-hygiene.sh`; record
      each verdict. Measured so far: `check-rule-routes` green (688 rules), `check-doc-values` green (6 roles),
      `check-doc-routes` green after the routing-row figure was corrected (363 references), `check-openspec-hygiene`
      exit 1 over the seven ignored work-in-progress change directories that carry no `x-issue:` — the same seven this
      tree carried before the change, and the over-long-requirement count unchanged at 289 (baseline 289).
- [ ] 2.3 Land: commit on `fix/issue-1391-a-base-red-step-that-names-no-case-waived`, publish the pull request through
      the forge, and close item #1391 with `tools/issues/close.sh --landed <merge commit>`.
