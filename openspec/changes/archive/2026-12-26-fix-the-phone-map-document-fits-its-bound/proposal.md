# `guidelines/UIPhoneMap.md` is cut back under the routed-document bound

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `65927e0d5` (2026-12-24):

```
$ SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh
doc-context: UIPhoneMap.md bytes=33142 lines=426 (bound 32000 bytes)
{"document":"UIPhoneMap","fingerprint":"bedd797549ce3edfabadc586adbc3fc30409c600db7cce713923e438696a0c7c","measurement":"33142","verdict":"violation","baseline":"","title":"the normative document is past its size bound","claim":"guidelines/UIPhoneMap.md is 33142 bytes in 426 lines, past the row's bound of 32000 bytes (~400 lines at 80 bytes/line)"}
```

The row's bound is the requirement's: `openspec/specs/documentation-ownership/spec.md`, "The routing cost is
measured" — *A document that a route names SHALL cost at most 32 000 bytes*. `AGENTS.md`'s Documentation Map
names `UIPhoneMap.md`, so the document is routed and the 32 000-byte bound applies. Every one of its sections
is **under** the 12 000-byte section bound (the largest, section 7b, is 8.0 kB), so the condition is the
document's own and not its sections'.

**Root cause, one sentence.** `UIPhoneMap.md` carries section 8a "Daylight map palette (base map)", the
basemap-palette subject that `guidelines/MapStyling.md` owns — the routing table's stylesheet row already
reaches "day/night, basemap" — so the document holds a subject that belongs one document over and outgrows the
bound the requirement sets for a routed document.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads the two files' byte counts and the carrier of section 8a's heading; three cases, two red on HEAD
(`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docsize#thePhoneMapDocumentFitsItsBound` | fail — 33142 > 32000 | pass |
| `docsize#thePaletteSectionMovedToTheStylingDocument` | fail — section 8a is in UIPhoneMap.md, not MapStyling.md | pass |
| `docsize#theStylingDocumentFitsItsBound` | pass — 23070 ≤ 32000 (the counter-case that proves the ruler reads) | pass |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "The routing cost is measured".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` section 9 — it states the ruler ("the two
bounds, 12 000 bytes per routed section and 32 000 bytes for the entry document") and the sensor row that filed
this item. The change edits no requirement and no bound; it satisfies the one that stands, so section 9 owes no
edit.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'Daylight map palette'
LOOK: 1 matches in 1 files of the tree for 'Daylight map palette'
```

surface: 1 normative section (1 869 bytes) cut from one guideline and appended to another, its companion
rationale moved between the two `.why.md` files, 2 `AGENTS.md` rows and 7 `tools/doc-routes.json` references
(1 section entry and 3 named rules renamed to `MapStyling.md`, and 3 named rules moved off the
`guidelines/UI*.md` route onto the `guidelines/MapStyling.*` route) realigned — the census above and the
change's own diff.

## What Changes

- `guidelines/UIPhoneMap.md`: section 8a "Daylight map palette (base map)" (1 869 bytes) is removed; the
  document costs 31 273 bytes and its intro is unchanged.
- `guidelines/MapStyling.md`: section 8a is appended before section 17; the document costs 24 946 bytes.
- `guidelines/UIPhoneMap.why.md` / `guidelines/MapStyling.why.md`: the section-8a rationale moves with it and
  its pointer names the new companion.
- `tools/doc-routes.json`: the section-8a entry and its three named rules name `MapStyling.md`; the three rules
  leave the `guidelines/UI*.md` route and join the `guidelines/MapStyling.*` route, whose glob matches the
  document they name.
- `AGENTS.md`: section 8a moves from the phone-map row to the stylesheet row.

## Impact

Documentation and routing metadata only — `guidelines/UIPhoneMap.md`, `guidelines/MapStyling.md`,
`guidelines/UIPhoneMap.why.md`, `guidelines/MapStyling.why.md`, `AGENTS.md` and `tools/doc-routes.json`. No
compiled file is touched, so no Gradle task exists for the delta and the structural checks stand in. **Additive,
not breaking**: no rule statement, rule name or section number changes; the moved text is byte-for-byte the same
but for its one companion pointer. Rollback: `git revert` of the one commit.
