# Gate evidence stale after rebase

Branch `fix/issue-707-the-published-route-ends-at-the-node-the` was rebased onto `0f351fc907ea2859ed3f9fbea114220a1bb68377` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-after-fix-target.log
- green-after-fix-target.md
- host-route-target.log
- red-on-head-target.log
- red-on-head-target.md
- revert-check-target-green.log
- revert-check-target-last-node.md
- revert-check-target-red.log
- route-target-host-green.md
- TEST-com.naviveylin.route.RouteTargetPositionDeviceTest-red-on-head.xml
- TEST-com.naviveylin.route.RouteTargetPositionDeviceTest.xml
