# Move the six issue references out of `BuildEvidence.md`

## Root cause

`guidelines/BuildEvidence.md` states six rules with the tracker issue that motivated each — lines 82
(`issue #1279`), 143 (`#861`), 153 (`#921`), 154 (`#944`), 170 (`#1391`) and 257 (`#907`). The requirement
`documentation-ownership` "A guideline document carries one kind of text" puts the rule and its refusal path in
`<Concern>.md` and the measurement and the reversal in `<Concern>.why.md`; an issue reference is provenance, so
six sites carry text the normative layer must not hold.

## Single fix

Remove the six issue references — and the dated measurements bound to them at lines 82 and 153–154 — from
`guidelines/BuildEvidence.md`, and record them under the matching `## §4b`, `## §4d` and `## §4f` anchors of
`guidelines/BuildEvidence.why.md`. No rule statement, rule name or section number changes; the base document
keeps its own trailing pointer to the companion at the end of each section. The removal shrinks three of those
sections, so the size range the `AGENTS.md` routing row states for them is re-measured (1.7–6.7 kB → 1.7–6.5 kB).

## Blast radius

Documentation only — `guidelines/BuildEvidence.md`, `guidelines/BuildEvidence.why.md` and the `AGENTS.md`
routing row whose stated size range the removal moves. No compiled file is touched, so no Gradle task exists for
the delta and the structural checks stand in (`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
`tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the six references and the two dated measurements.

## Alternatives eliminated

- **Delete the references without moving them.** Rejected: the requirement's scenario keeps the measurement in
  the companion, and the issue number is the only surviving pointer to the decision that added the rule — a
  deletion loses provenance the tree has no second copy of.
- **Turn the sensor row off.** Rejected: the row encodes the requirement; a rule that is not measured is a rule
  that drifts (issue #843), so the tree is the thing to change.
- **Move all six to `BuildEvidence.recipes.md`.** Rejected: recipes carry commands and sample output; an issue
  number and its date are rationale, which the requirement places in `.why.md`.
