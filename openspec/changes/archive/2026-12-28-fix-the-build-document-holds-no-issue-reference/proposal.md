# `guidelines/Build.md` holds no issue-number provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `a459179f42fd49fa7f05e3467a39c47eac3659dd` (2026-12-28). The
`normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports `guidelines/Build.md` for the token
`issue` — two lines, one condition (fingerprint `771ab24adc0385620f426f14c892feb87fde536aea8183f5557df7cbb6c81898`):

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"Build"'
{"document":"Build","token":"issue","fingerprint":"771ab24adc0385620f426f14c892feb87fde536aea8183f5557df7cbb6c81898","measurement":"148","verdict":"violation", …}
{"document":"Build","token":"issue","fingerprint":"771ab24adc0385620f426f14c892feb87fde536aea8183f5557df7cbb6c81898","measurement":"162","verdict":"violation", …}
```

The item's recorded line 147 is now line 148 on this base; line 148 reads
`substitution is not part of the command the map names (issue #781, issue #779).` and line 162 reads
`compilation was green in the run and red on main (issue #1181).` (`evidence/sensor-on-HEAD.log`).

**Root cause, one sentence.** `guidelines/Build.md` states two rules beside their tracker-issue provenance —
`(issue #781, issue #779)` at `guidelines/Build.md:148` and `(issue #1181)` at `guidelines/Build.md:162` — so
the normative layer carries provenance the requirement `documentation-ownership` "A guideline document carries
one kind of text" sends to the `.why.md` companion.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). Three cases
over the two documents, run at `2026-12-28T19:45:38Z` on HEAD (`tests=3 failures=2`), green after the fix
(`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docpurity#theBuildDocumentCarriesNoIssueReference` | fail — 3 issue citations | pass — 0 |
| `docpurity#theComparisonRuleSurvivesInTheBuildDocument` | pass — rule text present | pass |
| `docpurity#theRationaleCompanionCarriesTheProvenance` | fail — `Build.why.md` absent | pass — #781, #779, #1181 present |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "A guideline document carries one kind
of text" and "A normative document carries no rationale and no procedure".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` §9 — the declared check rows and the
outcomes a run of one writes, including the `normative-purity` row whose outcome filed this item. The change
edits no requirement and no bound; it satisfies the one that stands, so §9 owes no edit and the change carries
no spec delta (`skip_specs: true`).

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issues? #[0-9]|\*\*#[0-9]|#[0-9]{3,}' --path guidelines/Build.md
LOOK: 2 matches in 1 files … for 'issues? #[0-9]|\*\*#[0-9]|#[0-9]{3,}'
lines 148, 162
```

surface: 2 sites over 1 file against 300 turns (`LOOP_CHILD_TURNS_MAX_WORKER=300`, threshold 30) — 2
issue-number citations removed from `guidelines/Build.md`, 1 rationale companion `guidelines/Build.why.md`
created (its `§3` anchor), 1 probe added, 0 routing rows changed; the census above and the change's own diff.

## What Changes

- `guidelines/Build.md`: drop `(issue #781, issue #779)` from §3 at line 148 and `(issue #1181)` from §3 at line
  162 — keeping every rule statement and refusal path intact.
- `guidelines/Build.why.md`: create the rationale companion, anchored at `## §3 Commands reference`, carrying the
  same provenance (#781, #779 and #1181).
- `openspec/changes/fix-the-build-document-holds-no-issue-reference/evidence/`: the probe, the red and green
  runs, the sensor readings and the structural-check log.

## Impact

Documentation only. The capability `documentation-ownership` gains no requirement delta; the normative
document loses two provenance citations and gains a rationale companion. No compiled file, module, manifest or
resource changes, so no Gradle task exists for the delta; rollback is `git revert` of the one commit.
