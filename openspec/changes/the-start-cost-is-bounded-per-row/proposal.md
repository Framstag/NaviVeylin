<!-- reconstructed: 2026-12-18 from issue #1354, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The sections one routing row names sum past every declared bound, and no row measures the cost of the row

## Why

- **Observed** ✗: `AGENTS.md`'s routing table names up to 14 sections in one row, and the four `tools/sensors/metrics/doc-context.sh` rows bound a section (12 000) and a document (32 000) and nothing else — so a row sums past every bound while each of its parts is legal.
- **Measured** ⊨: routing region of `AGENTS.md` (16 171 of its 30 834 bytes), section costs as the `routed-section` scope computes them, 2026-12-14: `guidelines/Backlog.md` §1, §3, §4, §5, §6 = **50 437**; `guidelines/UIPhoneMap.md` §7–§11 = 32 421; `guidelines/BuildEvidence.md` §4–§11 = 32 289; `guidelines/MapRendering.md` §1–§5 = 29 045; `guidelines/BuildGate.md` §2–§2e = 27 960. A session start
- **Blast radius** ⊨: 8 rows are past 20 000 bytes on today's tree.
- **Plan** ⊨: `openspec/changes/the-start-cost-is-bounded-per-row` — a fifth `routed-row` scope in `tools/sensors/metrics/doc-context.sh`, one registry row, two cases in `tools/sensors/tests/sensor-cases.sh`.
- **Not this item** ⊨: the section bound (12 000) stays; only two sections violate it (`guidelines/Backlog.md` §5 at 21 237, `guidelines/MapCar.md` §14 at 12 759).
- **Related** ⊨: the same aggregate-unmeasured shape as the issue the `tools/sensors/metrics/doc-context.sh` header names.
<!-- fingerprint: 511d876d8db2e36b95afcf217f5f84553e9457019df783c94459aa8e0eb3aadc -->
<!-- tier: b -->
<!-- change: the-start-cost-is-bounded-per-row -->

<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=73e41a26df3394879ecec5d3a42715a2e3dfb4e1321c3831cbb9209fdd6701be at=2026-12-15 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1354 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-start-cost-is-bounded-per-row`.
