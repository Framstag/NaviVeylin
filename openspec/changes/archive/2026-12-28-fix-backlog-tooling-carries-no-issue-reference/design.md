# Design — fix-backlog-tooling-carries-no-issue-reference

## Root cause

`guidelines/BacklogTooling.md` states three rules beside the tracker issue numbers that motivated them —
`issue #1467` at base line 81, `issue #751` at base line 152 and `issue #1133` at base line 229. The requirement `documentation-ownership`, "A normative
document carries no rationale and no procedure", sends an `issue #N` reference to the `.why.md` companion, and
the declared `normative-purity` row reports one `(BacklogTooling, issue)` condition (fingerprint
`0ac6c4d2d3c699b55dffa00bd98064be0db4d669c1dd5a594aae49872d4cbf8a`) whose clear path checks that no
matching reference remains outside a fenced quoted block. One mechanism explains all three: provenance written
into the normative layer instead of the companion.

## Single fix

Remove the three `issue #N` provenance parentheticals from `guidelines/BacklogTooling.md` (base lines 81, 152,
229) and record each number and its rationale in `guidelines/BacklogTooling.why.md`: `#1467` under the existing
`## §9 Checks — why` anchor, `#751` under a new `## §10 Portability — why` anchor and `#1133` under a new
anchor headed `Where an agent runs — why` in section 11. Both anchors name sections `guidelines/BacklogTooling.md`
carries (`## 10. Portability` at line 129, `## 11. Where an agent runs` at line 162). No rule statement, rule
name, section number or quoted block changes.

## Blast radius

Documentation only — `guidelines/BacklogTooling.md` and `guidelines/BacklogTooling.why.md`. No compiled file is
touched, so no Gradle task exists for the delta and the structural checks the gate's plan names stand in
(`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
`tools/check-openspec-hygiene.sh`), plus the change's own probe.

## Rollback

`git revert` of the one commit restores the three references in the normative document and removes the three
companion records.

## Alternatives eliminated

- **Delete the references without moving them.** Rejected: the issue number is the surviving pointer to the
  decision that added each rule, and the requirement's scenario keeps the provenance in the companion.
- **Turn the `normative-purity` row off.** Rejected: the row is the requirement's declared check, and disabling
  it would let rationale re-enter the layer it left.
- **Move the whole rules into the companion.** Rejected: the rule statements and their refusal paths are the
  normative text the base document must carry, and the requirement's declared check judges no prose.
