# `guidelines/BuildEvidence.md` is cut back under the routed-document bound

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `65927e0d5` (2026-12-24):

```
$ SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh
doc-context: BuildEvidence.md bytes=34306 lines=402 (bound 32000 bytes)
{"document":"BuildEvidence","fingerprint":"8bdcd0d5a3f0…","measurement":"34306","verdict":"violation","baseline":"",
 "title":"the normative document is past its size bound",
 "claim":"guidelines/BuildEvidence.md is 34306 bytes in 402 lines, past the row's bound of 32000 bytes (~400 lines at 80 bytes/line)"}
```

The row's bound is the requirement's: `openspec/specs/documentation-ownership/spec.md`, "The routing cost is
measured" — *A document that a route names SHALL cost at most 32 000 bytes*. `AGENTS.md`'s routing table names
`BuildEvidence.md` in two rows (the verdicts row, and the on-device row's trailing pointer), so the document is
routed and the 32 000-byte bound applies. Every one of its nine sections is **under** the 12 000-byte section
bound (the largest, §4d, is 6 726 bytes), so the condition is the document's own and not its sections'.

**Root cause, one sentence.** `BuildEvidence.md` carries its section 11 "Measuring a phone UI finding", the
on-device measurement subject that `guidelines/BuildNative.md` owns and that the routing table's on-device row
already reaches, so the document holds a subject that belongs one document over and outgrows the bound the
requirement sets for a routed document.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads the two files' byte counts and the carrier of section 11's heading; three cases, two red on HEAD:

| case | HEAD | after |
|---|---|---|
| `docsize#theEvidenceDocumentFitsItsBound` | fail — 34306 > 32000 | pass |
| `docsize#theSectionMovedToTheNativeDocument` | fail — section 11 is in BuildEvidence.md, not BuildNative.md | pass |
| `docsize#theNativeDocumentFitsItsBound` | pass — 15634 ≤ 32000 (the counter-case that proves the ruler reads) | pass |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "The routing cost is measured".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` §9 — it states the ruler ("the two bounds
(12 000 bytes per routed section, 32 000 bytes for the entry document)") and the sensor row that filed this
item. The change edits no requirement and no bound; it satisfies the one that stands, so §9 owes no edit.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'Measuring a phone UI finding'
LOOK: 8 matches in 8 files
```

surface: 1 normative section cut, 1 companion anchor moved, 2 guideline documents edited (BuildEvidence.md,
BuildNative.md), 2 companion sections moved (BuildEvidence.why.md → BuildNative.why.md), 1 stub retargeted
(Build.md section 11), 2 routing rows and 6 `tools/doc-routes.json` entries (1 section, 5 rules) realigned —
the census above and the change's own diff.

## What Changes

- `guidelines/BuildEvidence.md`: section 11 (2 890 bytes) and the title/intro clause that named its subject
  (75 bytes) are removed; every other section is unchanged and the document costs 31 341 bytes.
- `guidelines/BuildNative.md`: section 11 is appended between §10k and section 12; the document costs 18 523 bytes.
- `guidelines/BuildEvidence.why.md`: the section-11 rationale block is removed.
- `guidelines/BuildNative.why.md`: the same block is appended as its section-11 anchor, so the rationale
  follows its rules.
- `guidelines/Build.md`: the section-11 stub points at `BuildNative.md`.
- `AGENTS.md`: the verdicts row no longer names section 11 and its label drops the subject; the on-device
  row's trailing section-11 pointer is folded into its `BuildNative.md` list.
- `tools/doc-routes.json`: the five section-11 rule references and the section-11 entry move from the
  `guidelines/BuildEvidence.*` route to the `guidelines/BuildNative.*` route.

No rule statement, no rule name and no section number changes.

## Impact

The capability is `documentation-ownership`; no requirement text changes, so this change carries
`skip_specs: true` (see `.openspec.yaml`). The blast radius is documentation and routing metadata: three
normative documents, two companions, the entry document and the path → rules map. Rollback is `git revert` of
one commit — the cut moves text and rewrites pointers, so a revert restores both byte counts.
