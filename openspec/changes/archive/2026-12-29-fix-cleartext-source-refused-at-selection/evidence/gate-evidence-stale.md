# Gate evidence stale after rebase

Branch `fix/issue-1795-a-cleartext-repository-url-can-be-activa` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- gate-coverage-red-attribution.md
- gate-red.log
- green-TEST-MapManagerSourceSwitchPlanTest.xml
- mutation-TEST-MapManagerSourceSwitchPlanTest.xml
- red-TEST-MapManagerSourceSwitchPlanTest.xml
- TEST-com.naviveylin.data.HttpUrlFetcherTest.xml
- TEST-com.naviveylin.data.MapSourceRegistryTest.xml
- TEST-com.naviveylin.platform.mapmanager.MapManagerRepositoryTreeTest.xml
- TEST-com.naviveylin.platform.mapmanager.MapManagerSourceSwitchPlanTest.xml
- TEST-com.naviveylin.platform.mapmanager.MapManagerSourceSwitchResetTest.xml
