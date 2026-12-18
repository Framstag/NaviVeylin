<!-- reconstructed: 2026-12-18 from issue #711, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The split a routed section past the bound is meant to force has no case, only the condition that reports it

## Why

- **Observed** ✗: the scenario "A section carrying more than one question is split" says a routed section past 12 000 bytes is split into lettered sub-sections of at most 12 000 bytes each, and names `routed-read#bound`. That case (implemented 2026-10-29 for issue #197) prints every section's cost and cross-checks the requirement's ruler, but it cannot fail on an over-bound section: eight routed s
- **Consequence**: the name understates neither the ruler nor the print, but it overstates the case: a reader who trusts the Case line believes a missing split fails something in `tools/`. It fails no case; it files an item, which a person then splits. The WHEN's second trigger — "or answers more than one question" — has no case at all.
- **Why it was left**: restating the THEN inside the case would duplicate the bound in a second check, which the requirement forbids in its own words ("Each bound SHALL be the bound of the check that measures it"). So the choice is between narrowing the scenario's Case text to what the case asserts (the ruler and the print), leaving the split to the sensor row, or making a case that reads the sens
- **What a fix would be**: restate the Case line of the scenario so it names the ruler case for what it asserts and the sensor case for the filing, and say in the scenario body which half is a check's condition — or, if the owner wants the split itself gated, add a case that fails when a routed section is past the bound with no open condition carrying its identity.
- **Evidence** ⊨: `bash tools/check-doc-routes.sh --sizes` and `bash tools/check-doc-routes-selftest.sh --case routed-read#bound` on 2026-10-29; the eight over-bound sections are in `openspec/changes/archive/2026-10-29-fix-unbounded-agent-context/evidence/round-2-sizes.log`.
<!-- fingerprint: b3b829e93f37d98d9d3f37626a401255ce5f3c9bf9a5befac981007dfe5894f4 -->

<!-- prio: band=p3 score=5 sev=2 reach=1 conf=3 occ=1 basis=c21e4509cfba6fdf1ccb8ea5185076b17386ac5a88a6c8aca40514f0bf9b40c8 at=2026-11-10 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 711 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/fix-the-checks-bound-is-read-by-its-reader`.
