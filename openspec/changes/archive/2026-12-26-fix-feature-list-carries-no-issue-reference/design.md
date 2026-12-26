# Move the two issue references out of `FeatureList.md`

## Root cause

`guidelines/FeatureList.md` states two rules with the tracker issue that motivated each — line 158
(`issue #926`, on the classification's pending and stale states) and line 181 (`issue #914`, on the gate child
adding a classification line a change's own child missed). The requirement `documentation-ownership` "A guideline
document carries one kind of text" puts the rule and its refusal path in `<Concern>.md` and its rationale in a
companion; an issue reference is provenance, so two sites carry text the normative layer must not hold.

## Single fix

Remove the two issue references — and the dated conflation bound to the first — from `guidelines/FeatureList.md`,
and record them under the matching `## §4 The classification is the only human judgement, and an unclassified spec
stops the run` anchor of `guidelines/FeatureList.recipes.md`, the companion that already carries this document's
provenance (`issue #101`, `issue #103`). No rule statement, rule name or section number changes.

FeatureList has no `.why.md`; its `.recipes.md` is subtitled "the invocations, the gates and the provenance the
rules are read against", so the moved provenance lands there rather than in a new companion — the move that
`documentation-ownership`'s own scenario would send to a `<Concern>.why.md` where one exists.

## Blast radius

Documentation only — `guidelines/FeatureList.md` and `guidelines/FeatureList.recipes.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`). The `AGENTS.md`
routing row for the feature catalogue states a figure dated `measured 2026-11-10`; the row names no lettered
sub-section, so no check compares that figure, and this change leaves the dated reading where it stands.

## Rollback

`git revert` of the one commit restores the two references and the dated conflation.

## Alternatives eliminated

- **Delete the references without moving them.** Rejected: the issue number is the only surviving pointer to the
  decision that added the rule — a deletion loses provenance the tree has no second copy of.
- **Create `guidelines/FeatureList.why.md` for the two references.** Rejected: FeatureList has no `.why.md`
  today, its `.recipes.md` is the declared home of its provenance, and a new companion would add a file for two
  lines the existing companion already has room for.
- **Also move the `measured` token at line 185.** Rejected: it is a second `(document, token)` condition with its
  own fingerprint, tracked apart from this item's `issue` condition, so moving it here would exceed the item.
- **Turn the sensor row off.** Rejected: the row encodes the requirement, not a preference.
