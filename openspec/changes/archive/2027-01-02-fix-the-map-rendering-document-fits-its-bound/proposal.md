# `guidelines/MapRendering.md` is cut back under the routed-document bound

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `248e5f738c24` (2027-01-02):

```
$ SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh
doc-context: MapRendering.md bytes=32080 lines=380 (bound 32000 bytes)
{"document":"MapRendering","fingerprint":"790762bdb29701baaf48870aefbda18d30f039426d607b129d87d15b976ec312","measurement":"32080","verdict":"violation","baseline":"",
 "title":"the normative document is past its size bound",
 "claim":"guidelines/MapRendering.md is 32080 bytes in 380 lines, past the row's bound of 32000 bytes (~400 lines at 80 bytes/line)"}
```

`MapRendering.md` is the only normative document over the bound; the next largest is `BacklogWorkflow.md` at
31 427 bytes. The row's bound is the requirement's: `openspec/specs/documentation-ownership/spec.md`, "The
routing cost is measured" — *A document that a route names SHALL cost at most 32 000 bytes … a document past
that bound is the document's own condition rather than its sections'*. Every section of `MapRendering.md` is
under the 12 000-byte section bound (the largest, §1d, is 10 282 bytes), so the excess is the document's own.

**Root cause, one sentence.** `guidelines/MapRendering.md` §4 carries the dated measurement prose of the
follow-refresh policy — `**Measured on a physical phone 2026-12-26** … (0 pinned intervals against the
emulator's 29 %)`, seven lines — in the normative layer, while the document's own header routes history and
measurements to `guidelines/MapRendering.why.md`, so the document outgrows the bound the requirement sets
for a routed document.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads the two documents' byte counts, the carrier of the §4 measurement text and the rule §4 must keep;
three cases, two red on HEAD (`tests=3 failures=2`, 2027-01-02T14:5x Z), green after the fix
(`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docsize#theMapRenderingDocumentFitsItsBound` | fail — 32080 > 32000 | pass — 31 504 ≤ 32000 |
| `docsize#theMeasurementMovedToTheRationale` | fail — `MapRendering.why.md` lacks it, `MapRendering.md` carries it | pass — §4 of `why.md` carries it, `MapRendering.md` does not |
| `docsize#theRuleStillStatesThePolicy` | pass — §4 still states the rule (the counter-case that proves the ruler reads) | pass |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "The routing cost is measured".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` §9 — it states the ruler (the 12 000-byte
section bound and the 32 000-byte document bound) and the sensor row that filed this item. The change edits no
requirement and no bound; it satisfies the one that stands, so §9 owes no edit.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'Measured on a physical phone 2026-12-26'
LOOK: 1 matches in 1 files of .../item-2
LOOK-FILE: guidelines/MapRendering.md 1
```

surface: 1 measurement block (7 lines) moved from one routed document into its rationale companion, 1 pointer
line left behind, 1 `why.md` section added, 1 red probe; no section, no route and no named rule changes —
`tools/look.sh 'Measured on a physical phone 2026-12-26'` for the block, and `tools/look.sh 'follow frame is
requested BEFORE'` shows §4's named rule (`tools/doc-routes.json` line 302) is not among the matches the
change moves.

## What Changes

- `guidelines/MapRendering.md`: §4's `**Measured on a physical phone 2026-12-26** …` bullet (7 lines) is
  replaced by one pointer line to `MapRendering.why.md` §4, so the document costs under 32 000 bytes.
- `guidelines/MapRendering.why.md`: a new `## §4 …` section carries the moved bullet unchanged.

## Impact

- Affected files: `guidelines/MapRendering.md`, `guidelines/MapRendering.why.md`, and the change's own
  `evidence/`. No Android module, no Kotlin/Java source, no resource and no `tools/` engine file is touched.
- Additive to the rationale layer, subtractive from the normative layer; no requirement text, no bound, no
  route, no section number and no named rule changes.
- Rollback: revert the one commit; both documents return byte-for-byte to HEAD and the document row reads
  32 080 bytes and violation again. The measurement is not lost — it is carried by `MapRendering.why.md` §4.
