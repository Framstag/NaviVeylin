# Gate evidence stale after rebase

Branch `fix/issue-1787-chargingstationfeature-reads-tesla-desti` was rebased onto `c6b8f7e0bdcd1738caaf9002622fe0bb62a7c5da` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- build-cmake-case.log
- gate-red.log
- green-after-fix.catch2.xml
- green-after-fix.log
- green-after-fix.xml
- green-cmake-registered.ctest.xml
- green-cmake-registered.log
- green-cmake-registered.xml
- red-on-HEAD.catch2.xml
- red-on-HEAD.log
- red-on-HEAD.xml
- structural-checks.log
