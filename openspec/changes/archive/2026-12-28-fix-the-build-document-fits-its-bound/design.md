# Cut sections 5, 8 and 9 out of `Build.md`

## Root cause

`guidelines/Build.md` is 33 772 bytes, over the 32 000-byte bound the requirement `documentation-ownership` "The
routing cost is measured" sets for a document the routing table names. Every one of its 42 sections is under the
12 000-byte section bound (the largest, §9, is 9 069 bytes), so the excess is the document's own: it carries
§5 "Release versioning" (2 755 bytes), §8 "SBOM generation (CycloneDX)" (3 277) and §9 "License compliance"
(9 069) — 15 101 bytes of release, SBOM and licence subject matter that belongs in its own routed document.

## Single fix

Move the three sections to a new routed document, `guidelines/BuildRelease.md`, with their headings, numbers and
bodies unchanged under a title and intro, and leave three stubs in `guidelines/Build.md` (`Moved to
\`BuildRelease.md\` §5`/`§8`/`§9`). Retarget every pointer that names the moved sections — `AGENTS.md`,
`guidelines/Regulatory.md`, `guidelines/Regulatory.recipes.md`, `guidelines/Build.md` itself and the comment in
`tools/tests/check-jvm-test-graph-selftest.sh` — and move the `tools/doc-routes.json` §5/§9 entries and seven §5
named rules from `Build.md` to `BuildRelease.md`, adding a `guidelines/Build[.R]*` route for `Build.md` and its
shared recipe companion that carries `BuildRelease.md` §5, §8 and §9 and those rules. No rule statement, rule name or section number changes.

## Blast radius

Documentation and routing metadata only — `guidelines/Build.md`, `guidelines/BuildRelease.md` (new),
`guidelines/Regulatory.md`, `guidelines/Regulatory.recipes.md`, `AGENTS.md`, `tools/doc-routes.json` and one
comment in `tools/tests/check-jvm-test-graph-selftest.sh`. No compiled file is touched, so no Gradle task exists
for the delta and the structural checks stand in (`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
`tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`).

## Rollback

`git revert` of the one commit. The cut moves text and rewrites pointers; a revert restores both byte counts and
every reference.

## Alternatives eliminated

- **Cut the three sections instead of moving them.** §5, §8 and §9 each state rules and facts that existing
  routes and guidelines cite; deleting them loses a routed subject rather than moving it. Rejected.
- **Raise the document bound.** The bound is the requirement's (`documentation-ownership` "The routing cost is
  measured"); editing it to fit one document is the reverse of the item. Rejected.
- **Move the sections into an existing Build-family document.** `BuildNative.md` could absorb §9 and `BuildGate.md`
  or `BuildTests.md` could absorb §5 or §8 by byte count, but that splits the release/SBOM/licence family across
  unrelated documents and rewrites their subjects; one new routed document keeps the family together and one
  route names it. Rejected.

## Spec delta

None (`skip_specs: true`, see `.openspec.yaml`). The change edits no requirement text: it satisfies
`documentation-ownership` "The routing cost is measured" by bringing a routed document back under its bound and
keeping its cut sections in another routed document under the same bound.
