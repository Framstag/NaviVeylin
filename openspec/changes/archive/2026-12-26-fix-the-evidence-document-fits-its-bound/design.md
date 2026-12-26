# Cut section 11 out of `BuildEvidence.md`

## Root cause

`guidelines/BuildEvidence.md` is 34 306 bytes, over the 32 000-byte bound the requirement
`documentation-ownership` "The routing cost is measured" sets for a document the routing table names. Every
one of its nine sections is under the 12 000-byte section bound (the largest, §4d, is 6 726 bytes), so the
excess is the document's own: it carries section 11 "Measuring a phone UI finding", the on-device pixel
measurement subject that `guidelines/BuildNative.md` owns. The routing table's on-device row already reaches
that subject, and the verdicts row reached `BuildEvidence.md` for it, so one subject had two routes.

## Single fix

Move section 11 to its owning document: cut it from `BuildEvidence.md` (with the title and the intro trimmed
of a subject the document no longer carries) and append it to `BuildNative.md` between §10k and section 12; move the
companion rationale with it; retarget the `Build.md` stub; drop the verdicts row's reference and its label's
subject, and fold the on-device row's trailing pointer into its `BuildNative.md` list; and move the section's
entry and its five rule references in `tools/doc-routes.json` from the `guidelines/BuildEvidence.*` route to
the `guidelines/BuildNative.*` route. No rule statement, rule name or section number changes.

## Blast radius

Documentation and routing metadata only — `guidelines/BuildEvidence.md`, `guidelines/BuildNative.md`,
`guidelines/BuildEvidence.why.md`, `guidelines/BuildNative.why.md`, `guidelines/Build.md`, `AGENTS.md` and
`tools/doc-routes.json`. No compiled file is touched, so no Gradle task exists for the delta and the
structural checks stand in.

## Rollback

`git revert` of the one commit. The cut moves text and rewrites pointers; a revert restores both byte counts
and every reference.

## Alternatives eliminated

- **Cut a section from `BuildEvidence.md` instead of moving it.** Its nine sections are each under the
  section bound, and section 11 is a subject another document already routes; cutting it would either lose a
  routed subject or duplicate it. Rejected.
- **Raise the document bound.** The bound is the requirement's (`documentation-ownership` "The routing cost
  is measured"); editing it to fit one document is the reverse of the item. Rejected.
- **Split into a third document.** The subject already has an owning document (`BuildNative.md`) with a
  route and a companion; a third document adds a route, a companion and a stub for no new capability.
  Rejected.

## Spec delta

None (`skip_specs: true`, see `.openspec.yaml`). The change edits no requirement text: it satisfies
`documentation-ownership` "The routing cost is measured" by bringing a routed document back under its bound.
