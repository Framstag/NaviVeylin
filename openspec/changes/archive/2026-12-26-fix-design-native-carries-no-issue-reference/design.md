# Move the issue reference out of `DesignNative.md`

## Root cause

`guidelines/DesignNative.md` §5b states the basemap-scan-format rule and closes its refusal path with the tracker
issue that motivated it — line 167, `(issue #716, change \`fix-basemap-scan-format\`)`. The requirement
`documentation-ownership` "A normative document carries no rationale and no procedure" puts the rule and its
refusal path in `<Concern>.md` and the measurement and the reversal in `<Concern>.why.md`; an issue reference is
provenance, so the one site carries text the normative layer must not hold.

## Single fix

Remove the `(issue #716, change \`fix-basemap-scan-format\`)` parenthetical from `guidelines/DesignNative.md`
line 167, and record the provenance under the matching `## §5b` anchor of `guidelines/DesignNative.why.md`. No
rule statement, rule name or section number changes; §5b stays routed at 6.5 kB.

## Blast radius

Documentation only — `guidelines/DesignNative.md` and `guidelines/DesignNative.why.md`. §5b costs 6 499 bytes and
loses ~45, so the `AGENTS.md` routing row's stated 6.5 kB is unmoved. No compiled file is touched, so no Gradle
task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the reference.

## Alternatives eliminated

- **Delete the reference without moving it.** Rejected: the requirement's companion keeps the provenance, and the
  issue number is the only surviving pointer to the decision that added the rule — a deletion loses provenance the
  tree has no second copy of.
- **Turn the sensor row off.** Rejected: the row encodes the requirement, and the requirement is the contract.
