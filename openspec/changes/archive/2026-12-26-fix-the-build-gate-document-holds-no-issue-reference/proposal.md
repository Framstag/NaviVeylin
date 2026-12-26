# `guidelines/BuildGate.md` holds no issue-number provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `7b302adc4` (2026-12-26). The `normative-purity` row of
`tools/sensors/metrics/doc-context.sh` reports `guidelines/BuildGate.md` for the token `issue` — six lines, one
condition (fingerprint `c99d3980613b6984433bc560692e7e630cf01ef2715453e41c9f661232760cf1`):

```
$ SENSORS_ID=normative-purity SENSORS_ROOT="$PWD" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"id":"normative-purity","scope":"normative-purity","threshold":1,"comparison":"boolean",\
"consecutive":2,"class":"improvement","fingerprint":{"fields":["document","token"]}}' \
    bash tools/sensors/metrics/doc-context.sh
{"document":"BuildGate","token":"issue","fingerprint":"c99d3980…","measurement":"119","verdict":"violation", …}
{"document":"BuildGate","token":"issue","fingerprint":"c99d3980…","measurement":"121","verdict":"violation", …}
{"document":"BuildGate","token":"issue","fingerprint":"c99d3980…","measurement":"139","verdict":"violation", …}
{"document":"BuildGate","token":"issue","fingerprint":"c99d3980…","measurement":"200","verdict":"violation", …}
{"document":"BuildGate","token":"issue","fingerprint":"c99d3980…","measurement":"234","verdict":"violation", …}
{"document":"BuildGate","token":"issue","fingerprint":"c99d3980…","measurement":"265","verdict":"violation", …}
```

The item's own line, 119, reads `… that fails on the host is not an answer about the tree (issue #796). A range
of a known file …`.

The row's rule is `openspec/specs/documentation-ownership/spec.md`, "A guideline document carries one kind of
text": the normative rules in `<Concern>.md`, their rationale in `<Concern>.why.md`, the procedure in
`<Concern>.recipes.md`. `AGENTS.md`'s Documentation Map routes the build gate to `guidelines/BuildGate.md`, so
that document is normative and the rule applies; its companion `guidelines/BuildGate.why.md` already states the
rationale for §2a, §2b and §2c.

**Root cause, one sentence.** `guidelines/BuildGate.md` still carries the issue-number provenance of its rules —
the six `issue #N` citations the row reports (lines 119, 121, 139, 200, 234, 265), the two citations the row's
per-line scan cannot see (the plural `issues #1006, #1083` at line 125 and the citation split across lines
135–136), and the two bare neighbour numbers `**#1145**`/`**#908**` at lines 260–261 — in the normative layer
instead of its rationale companion, so the document says what each rule is *and* where it came from, which the
"one kind of text" rule forbids.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads the two documents' issue citations; three cases, two red on HEAD (`tests=3 failures=2`), green after the
fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `purity#theBuildGateDocumentHoldsNoIssueCitation` | fail — 8 issue citations | pass |
| `purity#theBuildGateDocumentNamesNoBareIssueNumber` | fail — 2 bare numbers | pass |
| `purity#theRationaleCompanionCarriesTheProvenance` | pass — the companion carries the rationale (the counter-case that proves the ruler reads both documents) | pass |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "A guideline document carries one kind
of text".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` §9 — the declared check rows and the
outcomes a run of one writes, including the `normative-purity` row whose outcome filed this item. The change
edits no requirement and no bound; it satisfies the one that stands, so §9 owes no edit and the change carries
no spec delta (`skip_specs: true`).

**Surface, counted before the plan** (HEAD):

```
$ ./tools/look.sh 'issue #[0-9]' --path guidelines/BuildGate.md
LOOK: 10 matches in 1 files … for 'issue #[0-9]' in guidelines/BuildGate.md
lines 119, 121, 125, 136, 139, 200, 234, 260, 261, 265
```

surface: 10 issue-number citations removed from one normative document, their provenance added to its `.why.md`
companion (1 new bullet in §2a, 1 in §2b, 3 in §2c), 2 routing rows in `AGENTS.md` restated and 2 rule names in
`tools/doc-routes.json` renamed, and 1 probe over both documents — the census above and the change's own diff. Six of the ten lines are the row's own `issue` token; the row clears when none remains.

## What Changes

- `guidelines/BuildGate.md`: drop every issue-number citation — `(issue #796)`, `(issue #1007)`,
  `(issues #1006, #1083)` and the line-split `(issue`/`#1082)` and `(issue #1115 — …)` from §2a;
  `Since issue #971` from §2b; `(issue #1146)`, `**#1145**`/`**#908**` and `(issue #1154)` from §2c — keeping
  every rule statement and refusal path intact.
- `guidelines/BuildGate.why.md`: carry the same provenance under the section each citation anchored to.
- `AGENTS.md` and `tools/doc-routes.json`: the two routing rows whose stated section-size range the shrink moved
  (1.7–9.7 → 1.7–9.5 kB and 1.8–9.7 → 1.8–9.5 kB), and the two `§2c` rule names the citation removal renamed. No
  compiled file and no `openspec/` requirement text is touched.

## Impact

Documentation and its routing metadata only. Additive to the companion and to the two size figures, subtractive
from the normative document and the two rule names; the rollback is `git revert` of the one commit, which restores
every citation and figure and removes every added bullet.
