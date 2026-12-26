# Move the two issue references out of `BuildTests.md`

## Root cause

`guidelines/BuildTests.md` states two rules with the tracker issue that motivated each — `issue #1340` at
`guidelines/BuildTests.md:23` and `issue #887` at `:242`. The requirement `documentation-ownership` "A guideline
document carries one kind of text" puts the rule and its refusal path in `<Concern>.md` and the measurement and
the reversal in `<Concern>.why.md`; an issue reference is provenance, so two sites carry text the normative
layer must not hold.

## Single fix

Remove the two issue references from `guidelines/BuildTests.md` and record them under the matching `## §6` and
`## §6i` anchors of `guidelines/BuildTests.why.md`. No rule statement, rule name or section number changes; the
base document keeps its own trailing pointer to the companion.

## Blast radius

Documentation only — `guidelines/BuildTests.md` and `guidelines/BuildTests.why.md`. No compiled file is touched,
so no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the two references.

## Alternatives eliminated

- **Delete the references without moving them.** Rejected: the issue number is the only surviving pointer to the
  decision that added the rule, and the requirement's scenario keeps the provenance in the companion.
- **Turn the `normative-purity` row off.** Rejected: the row is the requirement's declared check, and disabling it
  would let rationale re-enter the layer it left.
- **Move the whole rule paragraph into the companion.** Rejected: the paragraph's rule statement and its guard —
  the case that refuses a literal — are the refusal path the normative document must carry, and the requirement's
  declared check judges no prose.
