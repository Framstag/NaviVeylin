# Gate evidence stale after rebase

Branch `fix/issue-1530-a-live-change-that-lost-its-files-is-rep` was rebased onto `30ff5662573d97e77adebefe09caac69284d2d12` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- gate.log
- gate-red.log
- green.log
- red-on-HEAD.log
- red-on-HEAD.xml
- tools_loop_tests_loop-mutations-selftest.sh-1971db544336930312ff5961561b7ed06f79e9f0.json
- tools_loop_tests_loop-mutations-selftest.sh.xml
- tools_loop_tests_loop-selftest.sh_--from-git_1971db544336930312ff5961561b7ed06f7.xml
- tools_tests_check-portability-selftest.sh.xml
