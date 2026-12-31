# NaviVeylin — Release Notes

## 2026-12-31-1

### Offline Maps & Data

- **Provide basemap download update control** — The map manager shows Download Basemap or Update Basemap when the active source offers a basemap.
  <!-- cap: basemap-ui#Provide basemap download/update control -->
- **Provide basemap download update control** — On a repository source, update installs the published basemap version slot.
  <!-- cap: basemap-ui#Provide basemap download/update control -->
- **Provide basemap download update control** — During a basemap download the basemap section shows a compact status line, with the full progress in active downloads.
  <!-- cap: basemap-ui#Provide basemap download/update control -->
- **Provide basemap download update control** — When a source switch deletes the basemap, the map view stops rendering it without an app restart.
  <!-- cap: basemap-ui#Provide basemap download/update control -->
- **An unencrypted repository source is marked** — An unencrypted repository URL is marked with the URL it applies to, and does not gate the source test.
  <!-- cap: map-source-selection#An unencrypted repository source is marked as such -->
- **A source switch replaces the previous** — A source switch replaces the previous source's listing and update state and checks the new source.
  <!-- cap: map-source-selection#A source switch replaces the previous source's listing and update state -->
- **Selecting a cleartext repository source respects** — A cleartext source the build's policy refuses is reported by URL and does not become the active source.
  <!-- cap: map-source-selection#Selecting a cleartext repository source respects the active build's transport policy -->
- **The repository URL field is presented** — The repository URL field shows the format it expects and uses URL input, so no space is inserted after a period.
  <!-- cap: map-source-selection#The repository URL field is presented as URL input with its format shown -->
- **An installed database that predates the** — The map manager names installed maps whose data predates the app's stylesheet and offers the replacement download.
  <!-- cap: map-updates#An installed database that predates the shipped stylesheet is reported -->
- **An installed map row reflects its** — An installed map with an update shows its localized name and a badge carrying the download size.
  <!-- cap: map-updates#An installed map row reflects its available update and transfer -->
- **An installed map row reflects its** — A running map update shows live percent and a cancel action on its installed row.
  <!-- cap: map-updates#An installed map row reflects its available update and transfer -->
- **The basemap overlay is not listed** — The basemap is not listed as an installed regional map, and a regional delete does not delete it.
  <!-- cap: map-updates#The basemap overlay is not listed as an installed map -->
- **The updates section stays compact on** — The updates section header keeps its title above the actions and leaves no blank band before the basemap.
  <!-- cap: map-updates#The updates section stays compact on a phone -->
- **The user can run the check** — The map manager offers a control that runs the check and reports when it completed and what it found.
  <!-- cap: map-updates#The user can run the check on demand -->
- **The user can run the check** — A check that cannot complete states a localized reason, never the failure's class name.
  <!-- cap: map-updates#The user can run the check on demand -->

