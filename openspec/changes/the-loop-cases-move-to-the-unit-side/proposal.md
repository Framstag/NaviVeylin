<!-- reconstructed: 2026-12-18 from issue #1403, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The loop's decision cases pay a process each while its process cases drown them: the pyramid is upside down

## Why

- **Observed** ✗: the loop's suite puts its cheapest and its dearest assertions on the same side. A case that asserts a verdict costs what a process costs, and 185 cases that assert processes cost 81 % of the suite, so an engine delta pays 6 900 s for a set in which ~700 s is decisions that could run in-process in a fraction of a second.

- **Evidence** ⊨: measured on this host, 2026-12-15. `--group core` → **22 cases, 25.99 s of case time, 4.89 s elapsed** — a `core#` case calls `Budget.decide(state, request)` in the same JVM with `request.now` injected, ~0.2 s each. Against that: `run` 185 cases **5 412 s** (29 s each), `prompt` 22 cases 635 s, `prescreen` 44 cases 325 s, `report` 47 cases 309 s, `worktree` 30 cases 245 s, everyt

- **The pyramid is inverted** ⊨: the decision cases — prescreen, report, labels, state, block, census, measure, repeat, trim, usage, ~250 cases — sit on the integration side and pay a process per assertion, while the 185 process cases sit beside them and dominate the wall clock. In a pyramid the decisions are many and cheap and the process cases are few and dear; here both are the same side.

- **The seam already exists** ⊨: `tools/loop/core/` carries eleven classes (`State`, `Classify`, `Report`, `Budget`, `Tick`, `Spend`, `CaseList`, `Json`, `Bounds`, `AgentCommand`) and the clock is already an input (`Request.now`), which is why a case about a deadline is fast there and a sleep in the shell. The move adds the two biggest remaining decisions — the pre-screen's verdict and the report'

- **The change**: `openspec/changes/the-loop-cases-move-to-the-unit-side/` — the classification question (design D1), the typed core as the unit side (D2), the move order by measured cost (D3), one shell smoke per moved decision (D4), the shell suite as the integration tier (D5), the per-group before/after record (D6), and the explicit non-goal: no in-process harness for `run.sh` (D7).

- **Bound to the other two items** ⊨: this shrinks what a whole-set selection can grow to; #1401 gives the remaining slow tier to CI; #1399 narrows the case index. Together they are the three moves that make an engine item's gate affordable, and each is measurable on its own.
<!-- fingerprint: 612087c93ffcef10c65bcb90003d41973d5c27916febf1745b461da6853e5c45 -->
<!-- tier: b -->
<!-- change: the-loop-cases-move-to-the-unit-side -->

<!-- prio: band=p3 score=3 sev=1 reach=1 conf=2 occ=1 basis=908b86bc792596d9080d83e770c323632a53f9d4111ff4722c14e25e20db2667 at=2026-12-15 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1403 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-loop-cases-move-to-the-unit-side`.
