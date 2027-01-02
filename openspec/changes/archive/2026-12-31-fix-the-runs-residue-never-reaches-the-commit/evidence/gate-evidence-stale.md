# Gate evidence stale after rebase

Branch `fix/issue-1823-root-scratch-files-gate-run-log-and-a-ro` was rebased onto `b6153873b09619d4375eb0cec7e481f3f5031415` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- base-report-case-red.log
- green-census.log
- green-gate.log
- green-worktree.log
- measure.txt
- mut-1823.1.log
- mut-1823.2.log
- mut-1823.3.log
- mutations.log
- red-gate.log
- red-worktree.log
- TEST-green-gate.xml
- TEST-green-worktree.xml
- TEST-red-gate.xml
- TEST-red-worktree.xml
