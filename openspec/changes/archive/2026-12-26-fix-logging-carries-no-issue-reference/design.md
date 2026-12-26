# Move the tracker provenance out of `guidelines/Logging.md`

## Root cause

`guidelines/Logging.md` section 2 states the rule that every line the engine prints for a run fact is one of the
declared rows, beside the tracker issue and the failing site that motivated it — `(issue #907)` at
`guidelines/Logging.md:81`, whose paragraph runs `guidelines/Logging.md:80–82`. The requirement
`documentation-ownership` "A guideline document carries one kind of text" puts the rule and its refusal path in
`<Concern>.md` and the rationale in a companion, so line 81 carries text the normative layer must not hold.

## Single fix

Remove the provenance clause — `(issue #907)` and the `driver#everyPrintOnlySiteIsConverted` failure it explains —
from the `guidelines/Logging.md:80–82` sentence, and record it under the `Native log integration (NaviVeylin
side)` anchor of `guidelines/Logging.recipes.md`, the companion that already carries this document's provenance
(`issue #125`). No rule statement, rule name or section number changes; the normative document keeps its section-2
rule bullet.

Logging has no `.why.md`; its `.recipes.md` is the declared home of its provenance (`issue #125`), so the moved
provenance lands there rather than in a new companion — the move that `documentation-ownership`'s own scenario
would send to a `<Concern>.why.md` where one exists.

## Blast radius

Documentation only — `guidelines/Logging.md` and `guidelines/Logging.recipes.md`. No compiled file is touched, so
no Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the reference and removes the companion line.

## Alternatives eliminated

- **Delete the reference without moving it.** Rejected: the issue number is the only surviving pointer to the
  decision that added the rule — a deletion loses provenance the tree has no second copy of.
- **Create `guidelines/Logging.why.md` for the reference.** Rejected: Logging has no `.why.md` today, its
  `.recipes.md` already carries this document's provenance (`issue #125`), and a new companion would add a file
  for one line the existing companion has room for.
- **Also move the `measured` token at line 52.** Rejected: it is a second `(document, token)` condition with its
  own fingerprint, tracked apart from this item's `issue` condition, so moving it here would exceed the item.
- **Turn the sensor row off.** Rejected: the row encodes the requirement, not a preference.
