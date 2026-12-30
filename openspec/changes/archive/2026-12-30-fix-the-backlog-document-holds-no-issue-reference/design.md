# The backlog document holds no issue-number provenance

## Root cause

`guidelines/Backlog.md` is a normative document — `AGENTS.md`'s Documentation Map routes the backlog to it — and
the rule `documentation-ownership` "A guideline document carries one kind of text" puts the rules in the document
and their rationale in its companion. The `epic-stalled` rule paragraph still carries the run figures and `issue
#938` at line 107, which the `normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports for
`Backlog`/`issue`. The document therefore says what the rule is and the history that produced it.

## Single fix

Remove the run figures and `issue #938` from the `epic-stalled` paragraph of `guidelines/Backlog.md`, leaving
every rule name, rule statement, refusal path, verdict name and case name intact, and state the same rationale
in `guidelines/Backlog.why.md` under the existing section-3 anchor (`## §3 What the tracker holds — why`). No
section number moves, no rule is renamed and no routing row changes: `check-doc-routes.sh` and
`check-rule-routes.sh` already resolve every named section and rule.

## Blast radius

`guidelines/Backlog.md` and `guidelines/Backlog.why.md` only. No compiled file is touched, so no Gradle task
exists for the delta; the structural checks that stand in are `bash tools/check-doc-routes.sh`,
`bash tools/check-rule-routes.sh`, `bash tools/check-openspec-hygiene.sh`,
`bash tools/check-todo-references.sh` and `bash tools/check-case-names.sh`, plus the change's own probe and the
`normative-purity` sensor row.

## Rollback

`git revert` of the one commit. The change removes one clause from a rule paragraph and adds one paragraph to
the companion; a revert restores the clause and removes the paragraph.

## Alternatives eliminated

- **Leave the rationale in `guidelines/Backlog.md` and accept the sensor violation.** Rejected: the rule
  `documentation-ownership` "A guideline document carries one kind of text" forbids rationale in the normative
  layer and the `normative-purity` row reports it as a violation.
- **Delete the provenance outright instead of moving it.** Rejected: the companion `guidelines/Backlog.why.md`
  exists to carry the rationale; deleting it would lose the measured run figures that explain why a stalled
  container takes no slot.
- **Move the text to `guidelines/Backlog.recipes.md`.** Rejected: the run figures are rationale for the rule
  (why the bound arm exists), not a procedure to run; the rationale companion's section 3 already carries the
  history of the other section-3 rules.
