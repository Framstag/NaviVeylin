# The build document holds no issue-number provenance

## Root cause

`guidelines/Build.md` is a normative document — `AGENTS.md`'s Documentation Map routes build questions to it —
and the rule `documentation-ownership` "A guideline document carries one kind of text" puts the rules in the
document and their rationale in its companion. The document still carries the provenance of two rules as issue
citations: `(issue #781, issue #779)` at `guidelines/Build.md:148` and `(issue #1181)` at `guidelines/Build.md:162`.
Both are in §3, a section the `normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports as the same
`Build`/`issue` condition (fingerprint `771ab2…`). The document therefore says what each rule is *and* where it
came from, which the rule forbids.

## Single fix

Move the provenance out of the normative layer: delete `(issue #781, issue #779)` and `(issue #1181)` from
`guidelines/Build.md`, leaving every rule statement and refusal path intact, and create `guidelines/Build.why.md`
with a `## §3 Commands reference` anchor that states the same provenance (#781, #779 and #1181). No rule name,
rule statement, section number or pointer in `guidelines/Build.md` changes.

## Blast radius

`guidelines/Build.md` and the new `guidelines/Build.why.md`, plus the change's evidence directory. The existing
`tools/doc-routes.json` route `guidelines/Build.*` already covers the companion, so no routing row and no rule
name changes. No compiled file is touched, so no Gradle task exists for the delta; the structural checks that
stand in are the checks the gate maps for a `guidelines/**` delta (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`,
`tools/check-todo-references.sh`, `tools/check-case-names.sh`), plus the change's own probe.

## Rollback

`git revert` of the one commit. The change deletes two citation parentheticals and adds one companion file; a
revert restores the citations and removes the companion.

## Alternatives eliminated

- **Fix only the line the item names.** The sensor condition is per `(document, token)`; line 162 carries the same
  `issue` token under the same fingerprint, so the row stays red until both lines are cleaned.
- **Move the provenance into `guidelines/Build.recipes.md`.** The citations are rationale, not a command or
  transcript; the requirement sends rationale to `<Concern>.why.md` and procedure to `<Concern>.recipes.md`.
  `Build.recipes.md` has no §3 procedure to anchor the provenance to.
- **Move the rules themselves into the companion.** The rules are normative and the routing table reaches
  `Build.md` for them; moving a rule would break the route, not satisfy the purity rule.
- **Raise the row's bound or record an exemption.** The rule is the spec's, not the row's; an exemption would hide
  the provenance rather than move it.
