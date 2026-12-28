# `guidelines/Backlog.md` is cut back under the routed-document bound

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `1b4e33de2a0e` (2026-12-28):

```
$ SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh
doc-context: Backlog.md bytes=60952 lines=594 (bound 32000 bytes)
{"document":"Backlog","fingerprint":"01167e7da3ab24c5af6b27ec63329c7f962e20d164667c016de9789af94e3ee2","measurement":"60952","verdict":"violation","baseline":"",
 "title":"the normative document is past its size bound",
 "claim":"guidelines/Backlog.md is 60952 bytes in 594 lines, past the row's bound of 32000 bytes (~400 lines at 80 bytes/line)"}
```

The row's bound is the requirement's: `openspec/specs/documentation-ownership/spec.md`, "The routing cost is
measured" — *A document that a route names SHALL cost at most 32 000 bytes*. `AGENTS.md`'s Documentation Map
names `Backlog.md` in the backlog row, so the document is routed and the 32 000-byte bound applies. Every one
of its sections is under the 12 000-byte section bound (the largest is §5a at 8 425 bytes), so the excess is
the document's own and not its sections'.

**Root cause, one sentence.** `guidelines/Backlog.md` carries the writer rules, the decision queue, the shaping
inbox and the how-an-item-becomes-work subject family — §5, §5a, §5b, §5c, §5d and §6, 30 821 bytes together — so
the concept document outgrows the bound the requirement sets for a routed document.

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads the documents' byte counts, the carrier of sections 5, 5a–5d and 6's headings and the stubs in `Backlog.md`;
three cases, two red on HEAD (`tests=3 failures=2`, 2026-12-28T18:14:19Z), green after the fix
(`tests=3 failures=0`):

| case | HEAD | after |
|---|---|---|
| `docsize#theBacklogDocumentFitsItsBound` | fail — 60952 > 32000 | pass — 30664 ≤ 32000 |
| `docsize#theWritingAndWorkSectionsMovedToTheirDocument` | fail — `BacklogWorkflow.md` does not exist | pass — headings 5, 5a–5d and 6 in `BacklogWorkflow.md`, 6 stubs in `Backlog.md` |
| `docsize#theToolingDocumentFitsItsBound` | pass — 21144 ≤ 32000 (the counter-case that proves the ruler reads) | pass — 21247 ≤ 32000 |

**Owning requirement:** `openspec/specs/documentation-ownership/spec.md`, "The routing cost is measured".
**Owning guideline section:** `guidelines/BacklogTooling.recipes.md` §9 — it states the ruler (the 12 000-byte
section bound and the 32 000-byte document bound) and the sensor row that filed this item. The change edits no
requirement and no bound; it satisfies the one that stands, so §9 owes no edit.

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'Backlog\.md[^`]*§(5|6)' --path tools
LOOK: 18 matches in 2 files of .../tools
LOOK-FILE: tools/loop/tests/cases/run-8.sh 2
LOOK-FILE: tools/doc-routes.json 16
```

surface: 6 normative sections (30 821 bytes) cut from one document into one new routed document, 6 stubs left
in `Backlog.md`, 1 new route and 16 references in `tools/doc-routes.json` realigned (sections and named rules),
1 `AGENTS.md` routing row split in two, and 3 document intros updated — `tools/look.sh 'Backlog\.md[^`]*§(5|6)'
--path tools` plus the change's own diff.

## What Changes

- `guidelines/Backlog.md`: sections 5, 5a, 5b, 5c, 5d and 6 (30 821 bytes) are replaced by stubs pointing at
  `BacklogWorkflow.md`; the document costs 30 664 bytes. Its intro points at the new document.
- `guidelines/BacklogWorkflow.md`: the new routed document carries sections 5, 5a, 5b, 5c, 5d and 6 with their
  headings and bodies unchanged, under a title and intro; the document costs 31 427 bytes.
- `AGENTS.md`: the backlog row names `Backlog.md` §1, §3 and §4, and a new row names `BacklogWorkflow.md` §5,
  §5a–§5d (with their costs) and §6.
- `guidelines/BacklogTooling.md`: the intro points at `BacklogWorkflow.md` for the writer rules and item flow.
- `tools/doc-routes.json`: the `Backlog.md` §5, §5a–§5d sections and the eleven named rules of §5a and §5b name
  `BacklogWorkflow.md`; a route for the Backlog family and its companion layers (`guidelines/Backlog[.W]*`)
  carries `BacklogWorkflow.md` §5, §5a–§5d and §6 and those rules; the `guidelines/Backlog.*` route keeps
  `Backlog.md` §3, §4, §14 and its loop index.

No rule statement, no rule name and no section number changes.

## Impact

The capability is `documentation-ownership`; no requirement text changes, so this change carries
`skip_specs: true` (see `.openspec.yaml`). The blast radius is documentation and routing metadata: two
normative documents plus one companion intro, the entry document and the path → rules map. Rollback is
`git revert` of one commit — the cut moves text and rewrites pointers, so a revert restores both byte counts.
