# Move the dated measurement out of `FeatureList.md` into its why companion

## Root cause

`guidelines/FeatureList.md` §4 carries the closing rationale paragraph that explains why the two-state split is
report-only — `guidelines/FeatureList.md:183–192`, whose `(measured 2026-11-20, …)` figure at `:185` is the site the
`doc-context` row's `normative-purity` scope reports. The requirement `documentation-ownership` "A guideline document
carries one kind of text" puts the rule and its refusal path in `<Concern>.md` and the rationale and its measurement
in `<Concern>.why.md`, so the paragraph carries text the normative layer must not hold.

## Single fix

Move the ten-line rationale paragraph `guidelines/FeatureList.md:183–192` whole into a new
`guidelines/FeatureList.why.md` under a `## §4` anchor naming the section it explains, and retarget the header
sentence at `guidelines/FeatureList.md:6` to name the companion. No rule statement, rule name or section number
changes; the normative document keeps its §4 rule bullet.

## Blast radius

Documentation only — `guidelines/FeatureList.md` and `guidelines/FeatureList.why.md`. No compiled file is touched, so
no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the paragraph and removes the companion.

## Alternatives eliminated

- **Delete the measurement without moving it.** Rejected: the mutation record and the reason the split is report-only
  are the evidence the rule was decided on, and the requirement keeps the rationale in the companion.
- **Turn the `normative-purity` row off.** Rejected: the row is the requirement's declared check, and disabling it
  would let rationale re-enter the layer it left.
- **Move the §4 rule bullet with the paragraph.** Rejected: the rule statement and its refusal path are the normative
  text the base document must carry, and the declared check judges no prose.
