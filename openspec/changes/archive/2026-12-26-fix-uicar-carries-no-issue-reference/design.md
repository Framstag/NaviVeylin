# Design — fix-uicar-carries-no-issue-reference

LOOP-ROUTE: guidelines/UICar.md §3a

## Root cause

`guidelines/UICar.md:126` writes the rule "the row's other deadline is the observation itself" and then appends
`(issue #995)` to the rule's own sentence. The normative layer states rules and their refusal paths; the issue that
produced a rule is the companion's, not the rule's. One mechanism explains the whole condition: the reference was
written into the normative sentence rather than into `guidelines/UICar.why.md`, where the same issue's rationale
already stands.

The `normative-purity` row of `tools/sensors/metrics/doc-context.sh` reads exactly this: its `purity_scan` reports
an `issue #[0-9]` occurrence in a normative document with the file and the line, and the row's claim is
`guidelines/UICar.md line 126 carries a issue the normative layer must not hold`.

## The single fix

Delete ` (issue #995)` from `guidelines/UICar.md:126`. The rule keeps every remaining word, and the rationale it
pointed at is already stated in the companion — `guidelines/UICar.why.md:14` carries `Issue #995, the same screen's
other stall:` and `:15` names `FavoriteRepository.init`. No sentence is moved because the move is already made; the
reference is the only thing the normative layer still held.

## Alternatives the evidence eliminated

- **Move the sentence to the companion.** The companion already carries the measurement and the history of this
  rule (`guidelines/UICar.why.md`, section 3a), so a move would copy a sentence the tree already has. Eliminated by
  reading the companion.
- **Edit the sensor to exempt `UICar`.** The requirement is general — a normative document SHALL NOT carry an
  `issue #N` reference — and an exemption would leave the same defect in every other document. Eliminated by the
  requirement's text.
- **Keep the reference and accept the condition.** The item is the condition; keeping it leaves the item unfixed.

## Blast radius

One file, one line, one deletion. No compiled file, no test source, no harness, no routing table and no bound is
touched. Nothing in the tree reads the reference except the `normative-purity` row, which measures the document's
text and not its meaning.

## Rollback

Re-append ` (issue #995)` to `guidelines/UICar.md:126`. The document returns to the base byte for byte.

## Open decisions

none
