# `guidelines/Design.md` holds no issue-number provenance in its normative layer

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `c29c7f5f8cdb733bcc13cb299021b67c8a6b2a0c` (2026-12-29). The
`normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports `guidelines/Design.md` for the token
`issue` — one line, one condition (fingerprint `137e9bfe016df23d08af61c7a91e3f015f34856719e8a49df8dbe565c78e37c1`):

```
$ SENSORS_ID=normative-purity SENSORS_ROOT="$PWD" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"id":"normative-purity","scope":"normative-purity","threshold":1,"comparison":"boolean",\
"consecutive":2,"class":"improvement","fingerprint":{"fields":["document","token"]}}' \
    bash tools/sensors/metrics/doc-context.sh
{"document":"Design","token":"issue","fingerprint":"137e9bfe…","measurement":"365","verdict":"violation", …}
```

The item's recorded line 364 is line 365 on this base; line 365 reads
`- **A handle the code opens is closed by the code that opened it** (issue #1195): `Files.list`, `Files.walk` and`
(`evidence/sensor-on-HEAD.log`).

**Root cause, one sentence.** `guidelines/Design.md` section 12 states the descriptor-handle rule beside its
issue-number provenance and the measurement that proved it — `(issue #1195)` at `guidelines/Design.md:365`, followed
by the six drifting sites and the `100 rounds … leave 200 descriptor(s) open` evidence — so the normative layer
carries provenance and rationale the requirement `documentation-ownership` "A guideline document carries one kind
of text" sends to the `.why.md` companion.

**Owning requirement.** `documentation-ownership` "A normative document carries no rationale and no procedure" and
"A guideline document carries one kind of text": the normative rules in `<Concern>.md`, their rationale in
`<Concern>.why.md`, the procedure in `<Concern>.recipes.md`.

**Red test.** `evidence/red-probe.sh` — `tests=3 failures=2` on HEAD
(`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`), green after the fix
(`evidence/green-after-fix.xml`, `evidence/green-after-fix.log`), run at `2026-12-29T22:40:25Z`:

| case | HEAD | after |
|---|---|---|
| `docpurity#theDesignDocumentCarriesNoIssueReference` | fail — 1 issue citation | pass |
| `docpurity#theRationaleCompanionCarriesTheProvenance` | fail — no `issue #1195` in `Design.why.md` | pass |
| `docpurity#theHandleRuleSurvivesInTheDesignDocument` | pass (counter-case) | pass |

**Surface.** 1 issue citation on 1 line in 1 normative file, plus the rationale sentence it anchors moved to its
companion, 0 cases or fixtures realigned — `./tools/look.sh 'issue #' --path guidelines/Design.md`
(`LOOK: 1 matches in 1 files`), and `tools/sensors/tests/sensor-cases.sh` reads only fixture documents for the
row, not `guidelines/Design.md`.

## What changes

Move the issue-number provenance `(issue #1195)` and the rationale/measurement sentence it anchors out of
`guidelines/Design.md` section 12 into `guidelines/Design.why.md`'s existing section-12 anchor
(`General engineering principles`), leaving the rule statement and refusal path intact.

This is a non-breaking documentation edit. Rollback is `git revert` of the one commit.

## Impact

- `guidelines/Design.md` section 12 — the handle rule keeps its statement; the citation and measurement evidence move out.
- `guidelines/Design.why.md` section 12 — one bullet carrying issue #1195 and the measurement.
- No requirement text, no route row, no compiled file and no test suite case changes.
