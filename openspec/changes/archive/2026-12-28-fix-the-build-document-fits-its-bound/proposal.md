# `guidelines/Build.md` is cut back under the routed-document bound

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `08a26117a3a7` (2026-12-28):

```
$ SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh
doc-context: Build.md bytes=33772 lines=521 (bound 32000 bytes)
{"document":"Build","fingerprint":"fd612b5301b4bb41788cf6cfb3f99a679a37bced1ad70d1fc1a23e4adee5e285","measurement":"33772","verdict":"violation","baseline":"",
 "title":"the normative document is past its size bound",
 "claim":"guidelines/Build.md is 33772 bytes in 521 lines, past the row's bound of 32000 bytes (~400 lines at 80 bytes/line)"}
```

The row's bound is the requirement's: `openspec/specs/documentation-ownership/spec.md`, "The routing cost is
measured" — *A document that a route names SHALL cost at most 32 000 bytes*. `AGENTS.md`'s Documentation Map
names `Build.md` in the build row and in the release row, so the document is routed and the 32 000-byte bound
applies. Every one of its 42 sections is **under** the 12 000-byte section bound (the largest, §9, is 9 069
bytes), so the excess is the document's own and not its sections'.

**Root cause, one sentence.** `guidelines/Build.md` carries its three release-side sections — §5 "Release
versioning" (2 755 bytes), §8 "SBOM generation (CycloneDX)" (3 277) and §9 "License compliance" (9 069), 15 101
bytes together — the release/SBOM/licence subject family, so the build document outgrows the bound the requirement
sets for a routed document.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads the two documents' byte counts, the carrier of sections 5, 8 and 9's headings and the stubs in `Build.md`;
three cases, two red on HEAD (`tests=3 failures=2`), green after the fix (`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docsize#theBuildDocumentFitsItsBound` | fail — 33772 > 32000 | pass — 18718 ≤ 32000 |
| `docsize#theReleaseSectionsMovedToTheirDocument` | fail — `BuildRelease.md` does not exist | pass — headings 5, 8 and 9 in `BuildRelease.md`, stubs in `Build.md` |
| `docsize#theTestDocumentFitsItsBound` | pass — 19724 ≤ 32000 (the counter-case that proves the ruler reads) | pass |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "The routing cost is measured".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` §9 — it states the ruler ("the two bounds
(12 000 bytes per routed section, 32 000 bytes for the entry document)") and the sensor row that filed this
item. The change edits no requirement and no bound; it satisfies the one that stands, so §9 owes no edit.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'Release versioning|SBOM generation|License compliance' --files --path guidelines
LOOK: 3 matches in 1 files of .../guidelines
LOOK-FILE: guidelines/Build.md 3
```

surface: 3 normative sections (15 101 bytes) cut from one document into one new routed document, 3 stubs left in
`Build.md`, 1 new route and 13 references in `tools/doc-routes.json` realigned (sections and named rules), 5
references in `AGENTS.md`, 2 in `guidelines/Regulatory.md`/`guidelines/Regulatory.recipes.md`, 1 in
`guidelines/Build.md` itself and 1 comment in `tools/tests/check-jvm-test-graph-selftest.sh` — the census above and
the change's own diff.

## What Changes

- `guidelines/Build.md`: sections 5, 8 and 9 (15 101 bytes) are replaced by stubs pointing at
  `BuildRelease.md`; the document costs 18 718 bytes. The §3 pointer to §9 is retargeted to
  `BuildRelease.md` §9.
- `guidelines/BuildRelease.md`: the new routed document carries sections 5, 8 and 9 with their headings and
  bodies unchanged, under a title and intro; the document costs 15 480 bytes.
- `AGENTS.md`: the release row and the license-compliance section name `BuildRelease.md`, and the release
  versioning paragraph points at `BuildRelease.md` §5.
- `guidelines/Regulatory.md`, `guidelines/Regulatory.recipes.md`: the license-compliance pointer names
  `BuildRelease.md` §9.
- `tools/doc-routes.json`: the `Build.md` §5/§9 sections and the seven §5 named rules name `BuildRelease.md`; a
  route for the Build document and its shared recipe companion (`guidelines/Build[.R]*`) carries `BuildRelease.md`
  §5, §8 and §9 and those rules; the `guidelines/Build.*` route keeps `Build.md` §3.

No rule statement, no rule name and no section number changes.

## Impact

The capability is `documentation-ownership`; no requirement text changes, so this change carries
`skip_specs: true` (see `.openspec.yaml`). The blast radius is documentation and routing metadata: three
normative documents, two guideline reference sites, the entry document and the path → rules map. Rollback is
`git revert` of one commit — the cut moves text and rewrites pointers, so a revert restores both byte counts.
