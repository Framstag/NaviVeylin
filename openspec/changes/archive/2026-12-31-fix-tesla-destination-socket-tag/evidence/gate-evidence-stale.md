# Gate evidence stale after rebase

Branch `fix/issue-1787-chargingstationfeature-reads-tesla-desti` was rebased onto `176bcfe786f7f0d17f2cad3a276bd76203e2983f` after its gate ran. The rebase rewrote the commits the gate read,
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
