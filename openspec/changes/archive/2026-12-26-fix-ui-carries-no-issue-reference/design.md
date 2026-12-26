# Move the issue reference out of `UI.md`

## Root cause

`guidelines/UI.md` states the §9 start-window rule with the tracker issue that motivated it — `issue #1328` at
`guidelines/UI.md:233`. The requirement `documentation-ownership` "A guideline document carries one kind of text"
puts the rule and its refusal path in `<Concern>.md` and the measurement and the reversal in `<Concern>.why.md`;
an issue reference is provenance, so one site carries text the normative layer must not hold.

## Single fix

Remove the `issue #1328` reference from `guidelines/UI.md:233` and record the number under the `## §9` anchor of
`guidelines/UI.why.md`. No rule statement, rule name, section number or anchor changes; the parenthetical keeps
the change and spec names it already carried.

## Blast radius

Documentation only — `guidelines/UI.md` and `guidelines/UI.why.md`. No compiled file is touched, so no Gradle
task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the reference.

## Alternatives eliminated

- **Delete the reference without moving it.** Rejected: the issue number is the only surviving pointer to the
  decision that added the rule, and the requirement's scenario keeps the provenance in the companion.
- **Turn the `normative-purity` row off.** Rejected: the row is the requirement's declared check, and disabling
  it would let rationale re-enter the layer it left.
- **Move the whole §9 start-window rule into the companion.** Rejected: the rule statement and its `SHALL` are
  the normative text the base document must carry, and the requirement's declared check judges no prose.
