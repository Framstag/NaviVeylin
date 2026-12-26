# The gate's two reds, and what each owes

The gate ran once on `2026-12-16` over the archived change and printed
`LOOP-GATE: tests=1230 failures=1 errors=1` (not retained — the tally is in `gate.log`), failing `tools/loop/tests/loop-selftest.sh --from-git 49b9e8fa --tier fast`
and `tools/check-openspec-hygiene.sh`. Both reds are this delta's, and neither is a defect in the fix.

Resolved in the round that adopted the branch: the three rows below are raised in `tools/loop/layout.tsv` and the
requirement is split under the 500-character bound.

## 1. The engine-file bounds the delta outgrew — `driver#noEngineFileExceedsItsBound`

    layout.tsv: report.sh is 1368 lines, past its bound of 1351
    layout.tsv: tests/cases/report.sh is 2464 lines, past its bound of 2403
    layout.tsv: tests/loop-case-index.sh is 815 lines, past its bound of 811

`tools/loop/layout.tsv` records a line bound per engine file and `driver#noEngineFileExceedsItsBound` refuses a file
past its row. The three rows the delta grew are the three it edited, and the ratchet's step — raise the row to the
file's new size in the same commit — was not taken. The next round owes three row updates: `report.sh` 1351 → 1368,
`tests/cases/report.sh` 2403 → 2464, `tests/loop-case-index.sh` 811 → 815, nothing else.

## 2. The new requirement is over the shipped-spec character bound — `tools/check-openspec-hygiene.sh`

    Shipped spec requirements over the 500-character bound: 290 (baseline 289).

The requirement this delta merges into `openspec/specs/agent-issue-loop/spec.md` ("The yield line prices a landing")
carries a body longer than the 500 characters the hygiene check allows a shipped requirement, so the count rose by
one over its recorded baseline. Nothing else in the hygiene output is this delta's (the missing `x-issue:` field and
the `settings-taxonomy-and-surface` report are older trees, reported not refused). The next round owes the paragraph
split: the sum (input, output, cacheRead, cacheWrite), the divisor and the dash stay in the requirement; the
`by epic:` precision note and the "never 0" clause move into the scenarios' THEN lines, which are not bounded.
