<!-- reconstructed: 2026-12-18 from issue #1038, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The run's state is typed: five scripts stop re-deriving it, and the 172 jq sites retire to one core

## Why

- **Observed** ✗: the run's state is strings end to end — 172 `jq` call sites across the five protocol scripts (`tools/loop/state.sh` 48, `report.sh` 55, `tools/loop/prescreen.sh` 34, `run.sh` 24, `lib.sh` 11), each a string expression over an untyped document and none unit-tested on its own; `report.sh:84-91` derives the run's six counts in six `jq` expressions that `tools/loop/state.sh` re-deriv
- **Evidence** ⊨: `grep -c 'jq ' tools/loop/{state,report,prescreen,run,lib}.sh` -> 48/55/34/24/11 (2026-11-17, base `6b0e01a7`); `sed -n '84,91p' tools/loop/report.sh` for the six counts; `grep -cE '"(cut|blocked|refused|skipped|falsified)"|resume-at|verdict:|mechanism=bound'` -> 47 outside the case file.
- **Change** ℹ: `openspec/changes/the-run-state-is-typed` — 2 requirements, 6 scenarios, `bash tools/check-change-readiness.sh openspec/changes/the-run-state-is-typed` -> `LOOP-CHANGE-READY: ok`.
- **Split** ℹ: child B of #951, re-cut 2026-11-23 from `loop-protocol-core-in-java`, which was refused as `too-wide`. The sibling `the-loop-core-exists-and-compiles` (child A) builds the core and its compile path; this child types the state and switches the five scripts, keeping every command line, exit code and human line.
- **Depends on** ⊨: `the-loop-core-exists-and-compiles` (child A) — the core, its digest cache and its case source exist before this change starts.
- **Consequence if it never lands** ⊨: the half of the protocol that decides what a run records stays untyped, so a rename is proven by the whole suite or by a device run — never by a compiler.
<!-- fingerprint: d545781d9ce6c266f395e9712cc686e4d92ec63f10a5400092c5b5012fe78ae8 -->
<!-- tier: b -->
<!-- change: the-run-state-is-typed -->

<!-- prio: band=p3 score=5 sev=2 reach=1 conf=3 occ=1 basis=b9ff232e72e844a60ef78502d52692cb3be3cacd0baaca271d17be1bc36b2023 at=2026-11-24 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1038 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-run-state-is-typed`.
