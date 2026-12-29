# The design document holds no issue-number provenance

## Root cause

`guidelines/Design.md` is a normative document — `AGENTS.md`'s Documentation Map routes architecture questions to
it — and the rule `documentation-ownership` "A guideline document carries one kind of text" puts the rules in the
document and their rationale in its companion. The document still carries the provenance of the section 12 handle rule as
an issue citation: `(issue #1195)` at `guidelines/Design.md:365`, followed by the measurement sentence naming the six
drifting sites and the `100 rounds … leave 200 descriptor(s) open` evidence. The `normative-purity` row of
`tools/sensors/metrics/doc-context.sh` reports that line for `Design`/`issue` (fingerprint `137e9bfe…`). The
document therefore says what the rule is *and* where it came from and what proved it, which the rule forbids.

## Single fix

Move the provenance out of the normative layer: delete `(issue #1195)` and the rationale/measurement sentence
after "whether the traversal happened to drain or not" from `guidelines/Design.md`, leaving the rule statement and
refusal path intact, and state the same provenance and measurement in `guidelines/Design.why.md` under its existing
section-12 anchor (`General engineering principles`). No rule name, rule statement, section number or pointer in
`guidelines/Design.md` changes.

## Blast radius

`guidelines/Design.md` and `guidelines/Design.why.md` only. The shrink does not move a routed section's priced
span or rename a rule `tools/doc-routes.json` names, so no routing row changes. No compiled file is touched, so no
Gradle task exists for the delta; the structural checks that stand in are the checks the gate maps for a
`guidelines/**` delta (`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
`tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh`), plus the
change's own probe.

## Rollback

`git revert` of the one commit. The change deletes one citation parenthetical and one rationale sentence from the
base document and appends one bullet to the companion; a revert restores the base text and removes the bullet.

## Alternatives eliminated

- **Delete the provenance outright.** Rejected: the spec scenario ("A rule sits in the companion, not the
  normative layer") keeps the rationale in the `.why.md`, so the evidence survives for a reader who asks why the
  rule exists.
- **Strip only `(issue #1195)` and leave the measurement sentence in section 12.** Rejected: the sentence is the
  evidence behind the rule and belongs beside the citation in the rationale layer; the rule statement is complete
  without it.
- **Edit the sensor row so `Design` is exempt.** Rejected: the rule applies to the document; exempting it hides
  the violation instead of moving the rationale to the layer that owns it.
