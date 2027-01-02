# `guidelines/MapRendering.md` holds no issue-number provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `248e5f738c2403e8068a3321000a6cb9ad00b623` (2027-01-02). The
`normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports `guidelines/MapRendering.md` for the
token `issue` — one line, one condition (fingerprint
`a87fa82c86eb80f9bd4ce501456e326e5182f9b82b30d7493b3945ea7eb89ef2`):

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"MapRendering"'
{"document":"MapRendering","token":"issue","fingerprint":"a87fa82c86eb80f9bd4ce501456e326e5182f9b82b30d7493b3945ea7eb89ef2","measurement":"345","verdict":"violation", …}
```

Line 345 reads
``  `mag` 16.0, issue #124): the follow render latency is **0.11 s** …`` inside the measured bullet at
`guidelines/MapRendering.md:344-350` (`evidence/sensor-on-HEAD.log`).

**Root cause, one sentence.** `guidelines/MapRendering.md` states §4's follow-refresh rule beside the tracker
issue that motivated its tuning — `issue #124` in the measured bullet at `guidelines/MapRendering.md:344-350` —
so the normative layer carries provenance the requirement `documentation-ownership` "A normative document carries
no rationale and no procedure" sends to the `.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two documents, run on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theMapRenderingDocumentCarriesNoIssueReference` | fail — 1 `issue #N` site | pass — 0 |
| `docpurity#theFollowRuleStays` | pass (counter-case) | pass |
| `docpurity#theMovedProvenanceIsInTheWhyCompanion` | fail — `MapRendering.why.md` lacks `#124` | pass |

The counter-case `theFollowRuleStays` is green on both sides: it asserts §4's rule statement
`Rule: The follow frame is requested BEFORE the overrun margin is exhausted` is still present, so the fix cannot
pass by deleting the rule. An item's recorded measurement is line 345; the row's fingerprint names the same
condition.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #[0-9]' --path guidelines/MapRendering.md
LOOK: 1 matches in 1 files … for 'issue #[0-9]'
guidelines/MapRendering.md:345
```

surface: 1 site over 1 file against 300 turns (`LOOP_CHILD_TURNS_MAX_WORKER=300`, threshold 30) — 1 measured
bulletin removed from `guidelines/MapRendering.md`, 1 anchor added to the existing `guidelines/MapRendering.why.md`
(its `§4`), 1 probe added, 0 routing rows changed; the census above and the change's own diff.

## What Changes

- `guidelines/MapRendering.md`: remove the measured bullet at §4 lines 344-350 — the only `issue #N` citation in
  the document — keeping every rule statement, section number and the follow-refresh rule at line 333 intact.
- `guidelines/MapRendering.why.md`: add the `## §4 Render Coalescing / Throttling` anchor carrying the same
  provenance (issue #124, the 0.11 s latency baseline and the `1 - 4.7/240 - 0.10 = 0.88` derivation).
- `openspec/changes/fix-the-maprendering-document-holds-no-issue-reference/evidence/`: the probe, the red and
  green runs, the sensor readings and the structural-check log.

## Impact

Documentation only. The capability `documentation-ownership` gains no requirement delta; the normative document
loses one provenance bullet and its rationale companion gains one anchor. No compiled file, module, manifest or
resource changes, so no Gradle task exists for the delta; rollback is `git revert` of the one commit.
