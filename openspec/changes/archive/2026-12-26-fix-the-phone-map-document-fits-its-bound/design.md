# Cut section 8a out of `UIPhoneMap.md`

## Root cause

`guidelines/UIPhoneMap.md` is 33 142 bytes, over the 32 000-byte bound the requirement
`documentation-ownership` "The routing cost is measured" sets for a document the routing table names. Every one
of its sections is under the 12 000-byte section bound (the largest, section 7b, is 8.0 kB), so the excess is
the document's own: it carries section 8a "Daylight map palette (base map)", the basemap-palette subject that
`guidelines/MapStyling.md` owns and that the routing table's stylesheet row already reaches ("stylesheets,
day/night, basemap"). One subject therefore sat in a document that does not own it.

## Single fix

Move section 8a to its owning document: cut it from `UIPhoneMap.md` and append it to `MapStyling.md` before
section 17; move the companion rationale with it (`UIPhoneMap.why.md` → `MapStyling.why.md`); change the
section's own companion pointer; move the section entry and its three named rules in `tools/doc-routes.json`
from the `UIPhoneMap.md` identity to the `MapStyling.md` identity, and move the three rules off the
`guidelines/UI*.md` route onto the `guidelines/MapStyling.*` route whose glob matches the document they name;
and move the section between the two `AGENTS.md` rows. No rule statement, rule name or section number changes.

## Blast radius

Documentation and routing metadata only — `guidelines/UIPhoneMap.md`, `guidelines/MapStyling.md`,
`guidelines/UIPhoneMap.why.md`, `guidelines/MapStyling.why.md`, `AGENTS.md` and `tools/doc-routes.json`. No
compiled file is touched, so no Gradle task exists for the delta and the structural checks stand in
(`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`).

## Rollback

`git revert` of the one commit. The cut moves text and rewrites pointers; a revert restores both byte counts and
every reference.

## Alternatives eliminated

- **Cut section 8a instead of moving it.** Its subject is a basemap rule `MapStyling.md` already routes; cutting
  it would delete a routed subject. Rejected.
- **Raise the document bound.** The bound is the requirement's (`documentation-ownership` "The routing cost is
  measured"); editing it to fit one document is the reverse of the item. Rejected.
- **Split `UIPhoneMap.md` into a third document.** The subject already has an owning document (`MapStyling.md`)
  with a route and a companion; a third document adds a route, a companion and a stub for no new capability.
  Rejected.

## Spec delta

None (`skip_specs: true`, see `.openspec.yaml`). The change edits no requirement text: it satisfies
`documentation-ownership` "The routing cost is measured" by bringing a routed document back under its bound.
