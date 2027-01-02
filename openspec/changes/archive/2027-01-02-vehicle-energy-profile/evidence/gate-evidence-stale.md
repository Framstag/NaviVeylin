# Gate evidence stale after rebase

Branch `fix/issue-1785-a-vehicle-profile-stores-the-car-s-energ` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- revert-check-1.4-red-VehicleProfileTest.xml
- revert-check-2.3-red-VehicleProfileTest.xml
- revert-check-bicycle-foot-red-VehicleSelectionTest.xml
- TEST-com.naviveylin.architecture.StructureReportTest.xml
- TEST-com.naviveylin.auto.host.DeepLinkDecisionTest.xml
- TEST-com.naviveylin.auto.host.DeepLinkReadTest.xml
- TEST-com.naviveylin.auto.navigation.DeepLinkLogMessageTest.xml
- TEST-com.naviveylin.auto.settings.PreferencesScreenTest.xml
- TEST-com.naviveylin.core.vehicle.VehicleProfileTest.xml
- TEST-com.naviveylin.core.vehicle.VehicleSelectionTest.xml
- TEST-com.naviveylin.data.AppSettingsTest.xml
- TEST-com.naviveylin.i18n.GermanTranslationCompletenessTest.xml
- TEST-com.naviveylin.ui.settings.SettingsRegistryTest.xml
- TEST-com.naviveylin.ui.settings.SettingsSurfaceTest.xml
