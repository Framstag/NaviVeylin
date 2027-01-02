# The MapRendering document holds no issue-number provenance

## Root cause

`guidelines/MapRendering.md` is a normative document — `AGENTS.md`'s Documentation Map routes map-rendering
questions to it — and the rule `documentation-ownership` "A normative document carries no rationale and no
procedure" puts the rules in the document and their rationale in its companion. §4 still carries the provenance
of the follow-refresh rule as a measured bullet: `issue #124`, with the 0.11 s physical-phone latency baseline,
at `guidelines/MapRendering.md:344-350`. That is the one condition the `normative-purity` row of
`tools/sensors/metrics/doc-context.sh` reports for `MapRendering`/`issue` (fingerprint `a87fa82c…`). The document
therefore says what the rule is *and* where its tuning came from, which the rule forbids.

## Single fix

Move the provenance out of the normative layer: delete the measured bullet at `guidelines/MapRendering.md:344-350`,
leaving the rule statement and its section intact, and add a `## §4 Render Coalescing / Throttling` anchor to
`guidelines/MapRendering.why.md` carrying the same provenance (#124 and the measured baseline). No rule name,
rule statement, section number or pointer in `guidelines/MapRendering.md` changes.

## Blast radius

`guidelines/MapRendering.md` and the existing `guidelines/MapRendering.why.md`, plus the change's evidence
directory. The existing `tools/doc-routes.json` glob `guidelines/MapRendering.*` already covers the companion, so
no routing row and no rule name changes. No compiled file is touched, so no Gradle task exists for the delta; the
structural checks that stand in are the checks the gate maps for a `guidelines/**` delta
(`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
`tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh`), plus the
change's own probe.

## Rollback

`git revert` of the one commit. The change deletes one bullet and adds one companion anchor; a revert restores the
bullet and removes the anchor.

## Alternatives eliminated

- **Fix only the line the item names (345) and keep the rest of the bullet.** The bullet at 344-350 is one
  rationale paragraph; its other lines carry the same measured provenance the rule forbids, and the probe's
  citation case counts the whole document rather than one line.
- **Move the provenance into `guidelines/MapRendering.recipes.md`.** The bullet is rationale (a dated latency
  baseline), not a parameter table or a measurement recipe; the requirement sends rationale to `<Concern>.why.md`.
  `MapRendering.recipes.md` carries the parameter tables and has no §4 procedure to anchor the bullet to.
- **Also move the `measured on the emulator 2026-10-12` clause embedded in the rule statement at line 338.** The
  sensor does not report it, the item names line 345 only, and the clause sits inside the rule text a
  `tools/doc-routes.json` entry names; touching it risks that entry for no red the row shows.
- **Raise the row's bound or record an exemption.** The rule is the spec's, not the row's; an exemption would hide
  the provenance rather than move it.
