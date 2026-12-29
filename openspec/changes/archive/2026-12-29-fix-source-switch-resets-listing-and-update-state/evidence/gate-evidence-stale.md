# Gate evidence stale after rebase

Branch `fix/issue-1794-a-source-switch-leaves-the-previous-sour` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-listing-TEST-MapManagerSourceSwitchResetTest.xml
- green-TEST-MapManagerSourceSwitchResetTest.xml
- mutation-listing-TEST-MapManagerSourceSwitchResetTest.xml
- mutation-update-TEST-MapManagerSourceSwitchResetTest.xml
- red-TEST-MapManagerSourceSwitchResetTest.xml
- TEST-com.naviveylin.data.MapUpdatesTest.xml
- TEST-com.naviveylin.platform.mapmanager.MapManagerInstalledUpdateRowTest.xml
- TEST-com.naviveylin.platform.mapmanager.MapManagerRepositoryTreeTest.xml
- TEST-com.naviveylin.platform.mapmanager.MapManagerSourceSwitchPlanTest.xml
