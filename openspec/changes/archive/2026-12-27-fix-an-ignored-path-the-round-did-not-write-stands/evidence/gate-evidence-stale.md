# Gate evidence stale after rebase

Branch `fix/issue-1496-a-path-the-project-ignores-and-the-round` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- focused-cases.log
- gate-attribution.md
- gate-cut.log
- gate.log
- gate-red.log
- green-on-change.log
- mutation-1496.3.log
- mutations-check.log
- red-on-HEAD.log
- red-on-HEAD.xml
- tools_loop_tests_loop-mutations-selftest.sh-5643bf9ceaa79d3a865771cdb1d69548dc3afb54.json
- tools_loop_tests_loop-mutations-selftest.sh-e79a8648f8505266acc7a761c6f7c51cf76d0d9b.json
- tools_loop_tests_loop-mutations-selftest.sh.xml
- tools_loop_tests_loop-selftest.sh_--from-git_1971db544336930312ff5961561b7ed06f79e9f0_--tier_fast-1971db544336930312ff5961561b7ed06f79e9f0.json
- tools_loop_tests_loop-selftest.sh_--from-git_42ff9c8115f224a77f4bd34b7c8bd53b8dc.xml
