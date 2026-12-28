# `guidelines/BacklogTooling.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `a459179f42fd49fa7f05e3467a39c47eac3659dd` (2026-12-28). The
`doc-context` row's `normative-purity` scope reports one condition per `(document, token)`; the `BacklogTooling`
`issue` condition (item #1631) reads:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh | grep 'BacklogTooling'
{"document":"BacklogTooling","token":"issue","fingerprint":"0ac6c4d2d3c699b55dffa00bd98064be0db4d669c1dd5a594aae49872d4cbf8a","measurement":"81","verdict":"violation",...}
{"document":"BacklogTooling","token":"issue","fingerprint":"0ac6c4d2d3c699b55dffa00bd98064be0db4d669c1dd5a594aae49872d4cbf8a","measurement":"152","verdict":"violation",...}
{"document":"BacklogTooling","token":"issue","fingerprint":"0ac6c4d2d3c699b55dffa00bd98064be0db4d669c1dd5a594aae49872d4cbf8a","measurement":"229","verdict":"violation",...}
```

The item recorded the condition at line 80 (the same line now sits at 81 on this base); the census prints every
`issue #` occurrence, seven in the file, of which the three outside fenced quoted blocks are the sites the row
reports:

```
$ tools/look.sh 'issue #' --path guidelines/BacklogTooling.md
LOOK: 7 matches in 1 files of .../guidelines/BacklogTooling.md for 'issue #'
LOOK-FILE: guidelines/BacklogTooling.md 7
guidelines/BacklogTooling.md:81:  dispatch spends every row's first exercise rather than needing one dispatch per due minute (issue #1467); the
guidelines/BacklogTooling.md:152:(issue #751).
guidelines/BacklogTooling.md:229:(`tools/loop/core/AgentCommand.java`, issue #1133). A reader keeps the name and the call site it already had and asks
```

(The four matches inside the fenced config block at base lines 177, 187, 198 and 200 are quoted text, which the
row's `purity_scan` skips; they stay.)

**Root cause, one sentence.** `guidelines/BacklogTooling.md` states three rules beside the tracker issue numbers
that motivated them — `issue #1467` at base line 81, `issue #751` at base line 152 and `issue #1133` at base
line 229 — so the normative layer carries provenance the requirement `documentation-ownership` "A normative
document carries no rationale and no procedure" sends to the `.why.md` companion, and the `(BacklogTooling, issue)`
condition clears only when no such reference remains outside a quoted block.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two files; two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theBacklogToolingDocumentCarriesNoIssueReference` | fail — 3 `issue #N` sites outside fences | pass — 0 |
| `docpurity#theMovedProvenanceIsInTheWhyCompanion` | fail — the numbers are not in the companion | pass |
| `docpurity#theWhyCompanionMayCarryProvenance` | pass (counter-case: the companion already carries `issue #667`) | pass |

**Owning capability and guideline section.** `openspec/specs/documentation-ownership/spec.md`, "A guideline
document carries one kind of text" (its scenario "A rule sits in the normative layer and its rationale in the
companion"); the condition itself is the declared `normative-purity` row under "A normative document carries no
rationale and no procedure", and the row's recipes are `guidelines/BacklogTooling.recipes.md` §9.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #' --path guidelines/BacklogTooling.md
LOOK: 7 matches in 1 files of .../guidelines/BacklogTooling.md for 'issue #'
```

surface: 3 sites in 1 normative document (3 edited lines, outside the quoted fence), plus 3 companion headings in
`guidelines/BacklogTooling.why.md` receiving the moved provenance — the census above.

## What Changes

- `guidelines/BacklogTooling.md`: remove the three `issue #N` provenance parentheticals at lines 81, 152 and 229;
  every rule statement, rule name, section number and quoted block stays as it was.
- `guidelines/BacklogTooling.why.md`: record `issue #1467` under the existing `## §9 Checks — why` anchor, and
  record `issue #751` and `issue #1133` under new anchors for section 10 (`Portability — why`) and section 11
  (`Where an agent runs — why`).

## Impact

Documentation only — `guidelines/BacklogTooling.md` and `guidelines/BacklogTooling.why.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks stand in. No spec delta is written
(`skip_specs: true`): no requirement text changes. Rollback: `git revert` of the one commit restores the
references.
