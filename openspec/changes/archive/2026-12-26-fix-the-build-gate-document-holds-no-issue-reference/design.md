# The build-gate document holds no issue-number provenance

## Root cause

`guidelines/BuildGate.md` is a normative document — `AGENTS.md`'s Documentation Map routes the build gate to it —
and the rule `documentation-ownership` "A guideline document carries one kind of text" puts the rules in the
document and their rationale in its companion. The document still carries the provenance of ten rules as issue
citations: six the `normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports (lines 119, 121, 139,
200, 234, 265), and four the row's per-line `issue #[0-9]` scan cannot see — the plural `issues #1006, #1083`
(line 125), the citation split across lines 135–136, and the bare `**#1145**`/`**#908**` (lines 260–261). The
document therefore says what each rule is *and* where it came from, which the rule forbids.

## Single fix

Move the provenance out of the normative layer: delete each citation from `guidelines/BuildGate.md`, leaving
every rule statement and refusal path intact, and state the same provenance in `guidelines/BuildGate.why.md`
under the section it anchors to — §2a for #796/#1007/#1006/#1083/#1082/#1115, §2b for #971, §2c for
#1146/#1154/#1145/#908. No rule name, rule statement, section number or pointer changes.

## Blast radius

`guidelines/BuildGate.md` and `guidelines/BuildGate.why.md`, plus the two routing rows the shrink moved in
`AGENTS.md` and the two rule names the removal renamed in `tools/doc-routes.json`. No compiled file is touched, so
no Gradle task exists for the delta; the structural checks that stand in are `bash tools/check-doc-routes.sh`,
`bash tools/check-rule-routes.sh`, `bash tools/check-openspec-hygiene.sh`, `bash tools/check-todo-references.sh`
and `bash tools/check-case-names.sh`, plus the change's own probe.

## Rollback

`git revert` of the one commit. The change deletes citation text and adds companion bullets; a revert restores
the citations and removes the bullets.

## Alternatives eliminated

- **Fix only the six lines the row reports.** The four citations the per-line scan misses are the same defect;
  leaving them means the document still holds provenance a reader must cross to the companion for, and the next
  stricter scan files the same item again.
- **Move the rules themselves, not just the provenance, into the companion.** The rules are normative and the
  routing table reaches `BuildGate.md` for them; moving a rule would break the route, not satisfy the purity
  rule.
- **Raise the row's bound or record an exemption.** The rule is the spec's, not the row's; an exemption would
  hide the provenance rather than move it.
