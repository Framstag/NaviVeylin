# Proposal — the begun-work rank reads the `fix/issue-*` refs once per pass

## Why

**Root cause.** `tools/loop/prescreen.sh:347` (`begun_branch_of`, added by #1541) asks git for the item's
branches with its own `git for-each-ref` while the pre-screen ranks the queue, so a pass over N candidates
spawns N `git for-each-ref` processes beside the `worktree.sh branch-state` each candidate that carries a branch
already owes. The sibling branch question `previous_attempt_branch_of` (`tools/loop/prescreen.sh:324`, called at
`:990`) re-reads the same ref namespace with a second per-item `for-each-ref`, so the pass pays two ref reads
per candidate. The pre-screen re-runs at every item boundary, so the cost is paid once per boundary, per run.

**Evidence, verified against the tree (issue #1578).** On the base commit `tools/look.sh 'for-each-ref' --path
tools/loop` names two sites inside those helpers (`tools/loop/prescreen.sh:329` and `:348`); the single
namespace read the fix introduces is not there. Measured 2026-12-21: a queue of 81 offers on the order of 160
subprocesses per pass. The red case counts git's own trace (`GIT_TRACE2_EVENT`, so git is never stubbed): it asserts one
`for-each-ref` over the whole namespace for the pass and none per candidate. On the base it fails at the first
assertion — there is no single pass read (`shared=0`), because each candidate's branch question spawns its own. After
the fix it passes.

**The red test.** `prescreen#theBegunRankCostsOneReadPerCandidate` (new,
`tools/loop/tests/cases/prescreen.sh`) runs the `six` scenario through `run_prescreen` with `GIT_TRACE2_EVENT`
set and asserts exactly one `for-each-ref` over `refs/heads/fix/issue-*` and none over
`refs/heads/fix/issue-N-*`. On the base it fails — the namespace is read per candidate, so there is no single pass
read (`shared=0`); after the fix it passes.

**Route.** The section that owns the queue's rank and its cost:

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

surface: 1 case added, 0 rewritten, 0 fixtures realigned — command: `tools/look.sh 'begun_branch_of|previous_attempt_branch_of' --path tools/loop` (6 matches in 3 files: the two helpers and their calls in `prescreen.sh`, the one case in `tests/cases/prescreen.sh`, the bound row in `layout.tsv`).

## Impact

- `tools/loop/prescreen.sh` — one ref read per pass, shared by `previous_attempt_branch_of` and
  `begun_branch_of`; the branches and their order are unchanged.
- `tools/loop/tests/cases/prescreen.sh`, `tools/loop/tests/loop-case-index.sh` — the new case.
- `tools/loop/layout.tsv` — the raised `prescreen.sh`, `tests/cases/prescreen.sh` and `tests/loop-case-index.sh` bounds.
- `guidelines/Backlog.recipes.md` — the rank paragraph names the read-once cost.
- Spec: `agent-issue-loop`, a new requirement "The pre-screen reads the item branch refs once per pass".

Additive: no verdict, label, queue order or state changes. Rollback is the revert of the two helper bodies and
the one read.

## Alternatives the evidence eliminated

- **A second rank pass over the offered set.** The item offers it ("one pass over the queue the rank orders").
  It was rejected: the offered set is already `verdict == queued` at
  `tools/loop/prescreen.sh:1161`, the only exclusion after that point is the epic-stalled reclassification in
  the jq rank (`:1219-1242`), and a second jq rank pass would cost more than the process it saves. The
  read-once hoist removes the per-candidate cost without a second pass.
