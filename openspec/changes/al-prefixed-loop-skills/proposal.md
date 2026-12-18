<!-- reconstructed: 2026-12-18 from issue #1012, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The agentic loop's engine skills carry no prefix, and the portability check does not cover them

## Why

- **Observed** ✗: `.pi/skills/` holds 30 skills of which 18 are the portable engine's (the tracker's verbs, the loop's measurement and analysis, the falsification harness, the portability proof) and 12 are this project's build, release and device recipes — and nothing in the tree distinguishes them. `tools/check-portability.sh` proves an engine names no project value, but its engine surface stops 
- **Evidence** ⊨: 18 project values across the 18 engine `SKILL.md` files (`grep -rIoiE 'naviveylin|libosmscout|gradlew|com\.naviveylin|app/src|osmscout' .pi/skills/… | wc -l`); 548 `.pi/skills/<name>` references to be renamed; `.pi/skills/fix-loop/` carries `REFERENCE.md` only, whose line 2 says "`SKILL.md` says where everything else is"; `tools/loop/loop.conf` holds `LOOP_WORKER_SKILLS` as an un
- **Plan** ⊨: the change `al-prefixed-loop-skills` — see `openspec/changes/al-prefixed-loop-skills/proposal.md`, `design.md` and `tasks.md`; the two deltas are `tooling-portability` (the `al-` claim) and `agent-issue-loop` (a configured skill name must resolve).
- **Stale paths swept in the same pass**: `.pi/skills/bugfix-loop` (9 refs, the directory became `fix-loop`), `fixture-skill` (5), `add-type-descriptions` (2), `update-libosmscout` (1), `agent-issue-loop` (1).
<!-- fingerprint: 0f6112245e79fcd6fde6f8933b026a5446855812740b1b433641c51c52ae43b9 -->
<!-- tier: b -->
<!-- change: al-prefixed-loop-skills -->

<!-- prio: band=p3 score=4 sev=2 reach=1 conf=2 occ=1 basis=2ef8f86cb3bcfc531954446b66a985482778abcd05ca3d65f0fd95cba8820544 at=2026-11-25 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1012 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/al-prefixed-loop-skills`.
