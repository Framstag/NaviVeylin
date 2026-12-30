# `guidelines/Backlog.md` holds no issue-number provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `cc04595a593e5618a09cecc566f603e9e8ebc5ab` (2026-12-30). The
`normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports one `Backlog` violation: the token
`issue` (fingerprint `7ee29e253a168860a9bedfc174e869f40a87f74a4565039ef2677c9b5201082c`, the item's condition) at
line 107, which reads
`` `prescreen#aContainerCutAtABoundTakesNoFurtherSlot`, issue #938: the run of 2026-11-15T19:32:41Z spent 51.3 of its ``
(`evidence/sensor-on-HEAD.log`). The item's line 93 named the same condition on an older base; two earlier
citations (#874 and #911) were moved to `guidelines/Backlog.why.md` by the change for #1615, and this item's
citation is the last one left in the normative document.

**Root cause.** `guidelines/Backlog.md` is the normative layer of its concern — `AGENTS.md`'s Documentation Map
routes the backlog to it — and its `epic-stalled` rule paragraph still carries the run figures and the `issue
#938` provenance instead of leaving the rule alone in the normative layer and its rationale in
`guidelines/Backlog.why.md`.

**Owning requirement.** `documentation-ownership` "A guideline document carries one kind of text": the normative
rules in `<Concern>.md`, their rationale in `<Concern>.why.md`, the procedure in `<Concern>.recipes.md`.

**Owning guideline section.** section 9 of `guidelines/BacklogTooling.recipes.md` — the declared check rows and
the outcomes a run of one writes, including the `normative-purity` row whose violation filed this item. The
change edits no requirement and no bound, so the change carries no spec delta (`skip_specs: true`).

**The red test** (`evidence/red-probe.sh`, `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). The probe
reads both documents; on HEAD `tests=3 failures=2` (timestamp 2026-12-30T01:14:03Z) and after the fix
`tests=3 failures=0` (timestamp 2026-12-30T01:14:26Z):

| case | HEAD | after |
|---|---|---|
| `purity#theBacklogDocumentHoldsNoIssueCitation` | fail — 1 issue citation | pass |
| `purity#theBacklogDocumentHoldsNoDatedMeasurement` | pass — counter-case | pass |
| `purity#theRationaleCompanionCarriesTheProvenance` | fail — 2 of 3 moved citations | pass |

**Surface, counted before the plan** (HEAD):

```
$ tools/look.sh 'issue #[0-9]' --path guidelines/Backlog.md
LOOK: 1 matches in 1 files … line 107
$ tools/look.sh 'measured' --path guidelines/Backlog.md
LOOK: 0 matches in 0 files
```

surface: 1 flagged occurrence in 1 rule paragraph of one normative document, its provenance added to its
`.why.md` companion under the existing section-3 anchor, and 1 probe over both documents.

## What Changes

- `guidelines/Backlog.md`: remove the run figures and `issue #938` citation from the `epic-stalled` rule
  paragraph, keeping the rule statement, verdict name, case names and clearing behaviour intact.
- `guidelines/Backlog.why.md`: add the stalled-container rationale paragraph to the existing section-3 anchor.
- No compiled file, no `openspec/` requirement text, no routing row and no rule name is touched.

## Impact

Documentation and its rationale companion only: subtractive from `guidelines/Backlog.md` and additive to
`guidelines/Backlog.why.md`. The rollback is `git revert` of the one commit, which restores the provenance in
the normative document and removes the companion paragraph.
