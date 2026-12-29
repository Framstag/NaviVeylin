# The backlog document holds no dated measurement

## Root cause

`guidelines/Backlog.md` is a normative document — `AGENTS.md`'s Documentation Map routes the backlog to it — and
the rule `documentation-ownership` "A guideline document carries one kind of text" puts the rules in the document
and their rationale in its companion. The document still carries two dated measurements in §3: line 92
`(measured 2026-11-12: …)` and line 121 `(measured 2026-11-14, issue #911)`, which the `normative-purity` row of
`tools/sensors/metrics/doc-context.sh` reports for `Backlog`/`measured`. The document therefore says what each rule
is *and* the measurement that proved it, which the rule forbids.

## Single fix

Move the two dated measurements out of `guidelines/Backlog.md`, leaving every rule statement and refusal path
intact, and state the same measurements in `guidelines/Backlog.why.md` under a new `## §3 What the tracker holds —
why` anchor naming §3, the section that carries both rules (`type-opaque` declared-type refusal, and a container's
child carrying a type of its own). No rule name, rule statement, section number or pointer changes.

## Blast radius

`guidelines/Backlog.md` and `guidelines/Backlog.why.md` only. The shrink does not move a routed section's priced
span or rename a rule `tools/doc-routes.json` names, so no routing row changes. No compiled file is touched, so no
Gradle task exists for the delta; the structural checks that stand in are `bash tools/check-doc-routes.sh`,
`bash tools/check-rule-routes.sh`, `bash tools/check-openspec-hygiene.sh`, `bash tools/check-todo-references.sh`
and `bash tools/check-case-names.sh`, plus the change's own probe.

## Rollback

`git revert` of the one commit. The change deletes two parenthetical measurements and adds a companion anchor
with two bullets; a revert restores the parentheticals and removes the anchor.

## Alternatives eliminated

- **Delete the measurements outright.** Rejected: the spec scenario ("A rule sits in the normative layer and its
  rationale in the companion") requires the measurement to live in the rationale companion under an anchor naming
  the rule's section, not to vanish; the provenance (the 2026-11-12 probe, issue #874, the 2026-11-14 re-read,
  issue #911) is the evidence the rules were built on.
- **Also strip the `issue #N` citations on the same lines into a second change.** Rejected: they carry a different
  `normative-purity` fingerprint (`Backlog`/`issue`) and are not this item's condition; this change removes the
  `measured` token only, though the line-121 citation moves with its measurement because it is part of the same
  parenthetical rationale.
- **Edit the sensor row so `Backlog` is exempt.** Rejected: the rule applies to the document; exempting it hides
  the violation instead of moving the rationale to the layer that owns it.
