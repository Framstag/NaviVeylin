# NaviVeylin — Release Notes

## 2026-12-28-1

### Routing & Turn-by-Turn

- **An instruction names what the manoeuvre** — Route instructions name the place a manoeuvre passes on both phone and car.
  <!-- cap: auto-navigation-hints#An instruction names what the manoeuvre passes -->
- **Car hint content** — Car hint shows the compact instruction, distance and arrival, and a large turn icon with roundabout exit number.
  <!-- cap: auto-navigation-hints#Car hint content -->
- **Hint teardown without host connection** — Ending a car session mid-navigation no longer throws or leaves hint updates running.
  <!-- cap: auto-navigation-hints#Hint teardown without host connection -->
- **The car hint carries the signposted** — Car hint title names the signposted motorway destination, e.g. "A8 → München".
  <!-- cap: auto-navigation-hints#The car hint carries the signposted destination in its compact title -->
- **A roundabout exit is identified by** — Car roundabout exits show their number on both the host maneuver type and the app icon.
  <!-- cap: auto/navigation-view#A roundabout exit is identified by its ordinal -->
- **Current and next step in host** — Car instruction panel shows current and next turn with icon, distance and street, updating as you drive.
  <!-- cap: auto/navigation-view#Current and next step in host instruction panel -->
- **Current street name shown during navigation** — Car navigation shows the current street name and ref in the ETA card, updating as you change roads.
  <!-- cap: auto/navigation-view#Current street name shown during navigation -->
- **Navigation ends when the car session** — Navigation ends when the car session ends after arrival, but keeps running before arrival.
  <!-- cap: auto/navigation-view#Navigation ends when the car session ends after arrival -->
- **Next turn maneuver in host instruction** — Car instruction panel shows the next turn with compact cue and icon, updating as you approach.
  <!-- cap: auto/navigation-view#Next turn maneuver in host instruction panel -->
- **Reroute keeps the navigation view on** — Rerouting keeps the car navigation view on screen with the map usable throughout.
  <!-- cap: auto/navigation-view#Reroute keeps the navigation view on screen -->
- **Route description screen** — Car route description screen lists remaining decisions from the current step, with distances and exit numbers.
  <!-- cap: auto/navigation-view#Route description screen -->
- **The car s navigation view offers** — Car navigation view has actions to change the destination and end the session.
  <!-- cap: auto/navigation-view#The car's navigation view offers a way to change the destination and to end the session -->
- **The car step keeps only what** — Car instruction cues show only the target and passing clause, not direction or exit number the icon draws.
  <!-- cap: auto/navigation-view#The car step keeps only what its icon cannot say -->
- **The instruction cue carries the whole** — Car instruction cue carries the whole instruction, including signposted motorway destinations.
  <!-- cap: auto/navigation-view#The instruction cue carries the whole instruction -->
- **The car instruction panel states when** — Car instruction panel states when you are off the planned route and still names the next manoeuvre.
  <!-- cap: auto/off-route-indicator#The car instruction panel states when the vehicle is off the planned route -->
- **Current road info shown in free** — Free driving shows the current road's name and ref on the phone map, moving clear of the vehicle marker.
  <!-- cap: current-road-info#Current road info shown in free driving (no active route) -->
- **One free driving road speed status** — Free-driving road and speed come from one shared status, so label and notification always agree.
  <!-- cap: current-road-info#One free-driving road/speed status feeds every surface and the notification -->
- **A known zero distance is not** — Notification and car hint show "0 m" for a known zero distance and "--" only when unknown.
  <!-- cap: navigation-ongoing-notification#A known zero distance is not an unknown distance -->
- **Free driving content** — Free-driving notification shows the current street and speed, with no destination guidance.
  <!-- cap: navigation-ongoing-notification#Free-driving content -->
- **Free driving content comes from the** — Free-driving notification uses the same road and speed status as the on-screen label.
  <!-- cap: navigation-ongoing-notification#Free-driving content comes from the free-driving status -->
- **Process survival during background driving** — Driving stays alive in the background, while no notification falsely claims navigation after a kill.
  <!-- cap: navigation-ongoing-notification#Process survival during background driving -->
- **Return to the app from the** — Tapping the car rail-widget turn hint returns to the app on Android Auto and Automotive OS.
  <!-- cap: navigation-ongoing-notification#Return to the app from the car rail widget -->
- **Surface parity** — Phone notification and car hint use the same instruction wording, distance and arrival labels.
  <!-- cap: navigation-ongoing-notification#Surface parity -->
- **Unknown free driving values leave no** — Unknown free-driving speed or road is omitted from the notification, with no empty fragment.
  <!-- cap: navigation-ongoing-notification#Unknown free-driving values leave no empty fragment -->
- **Route description list** — Expanded route description lists each step with icon, own-leg distance, own-leg time and exit number.
  <!-- cap: navigation-status-details#Route description list -->
- **Route progress rings on the routing** — Progress rings around the remaining time and distance glyphs show how much of the route is done.
  <!-- cap: navigation-status-details#Route progress rings on the routing status row -->
- **Routing status card is clickable** — Tapping the routing status card opens route details; its stop button ends navigation on its own.
  <!-- cap: navigation-status-details#Routing status card is clickable -->
- **An unpublished live distance is not** — Next-turn overlay falls back to the step's leg distance instead of showing a false 0 m.
  <!-- cap: next-turn-overlay#An unpublished live distance is not a fabricated zero -->
- **Driver seat readable font sizes** — Next-turn overlay text and icons are larger for readability from the driver's seat.
  <!-- cap: next-turn-overlay#Driver-seat readable font sizes -->
- **Next next hint** — Next-turn overlay shows the following manoeuvre when it is within 200 m, with its own exit number.
  <!-- cap: next-turn-overlay#"Next next" hint -->
- **Next turn overlay visible during navigation** — Next-turn overlay is visible during navigation and updates with each instruction.
  <!-- cap: next-turn-overlay#Next turn overlay visible during navigation -->
- **The second line carries the signposted** — Next-turn overlay shows signposted motorway destinations on its second line.
  <!-- cap: next-turn-overlay#The second line carries the signposted destination -->
- **Turn type icon** — Next-turn overlay icon follows the manoeuvre and shows roundabout exit numbers.
  <!-- cap: next-turn-overlay#Turn type icon -->
- **Reroute calculation progress is exposed** — Reroute progress is shown as a percentage on the car map surface without covering the map.
  <!-- cap: rerouting-visual-feedback#Reroute calculation progress is exposed -->
- **Rerouting state is exposed in navigation** — Rerouting state now ends cleanly on success, failure or cancellation, keeping guidance intact.
  <!-- cap: rerouting-visual-feedback#Rerouting state is exposed in navigation state -->
- **Solid red tint on status card** — Navigation status card shows a subtle solid red tint while off route.
  <!-- cap: rerouting-visual-feedback#Solid red tint on status card during rerouting -->
- **Analysed segment is highlighted on the** — Analysed route segment is highlighted on the map and clears when analysis ends or navigation starts.
  <!-- cap: route-analysis#Analysed segment is highlighted on the map -->
- **Analysed step is locatable on the** — Selecting a route step moves and zooms the map to show its segment completely.
  <!-- cap: route-analysis#Analysed step is locatable on the map -->
- **An analysis is created only by** — Routes acquired outside a route session show no analysed step or highlight.
  <!-- cap: route-analysis#An analysis is created only by the selector that owns it -->
- **A step s values are its** — Routes no longer show numbers on the start line or borrow a neighbouring step's values.
  <!-- cap: route-analysis#A step's values are its own, never a neighbour's -->
- **Rows are derived from the route** — Route rows now merge straight-on turns and informational steps, matching phone and car lists.
  <!-- cap: route-analysis#Rows are derived from the route's steps -->
- **Step values describe the step s** — Each route row now shows its own leg's distance and time, formatted in the device locale.
  <!-- cap: route-analysis#Step values describe the step's own leg -->
- **The route s start anchor is** — The start line now sits at the route's published start position and owns no leg.
  <!-- cap: route-analysis#The route's start anchor is the published start position -->
- **A failed route calculation during navigation** — A failed car route calculation during navigation is shown on the map surface for a short time.
  <!-- cap: route-calculation-feedback#A failed route calculation during navigation is reported on the map surface -->
- **A notice the navigation view replaces** — Car calculation notices now stay visible for a minimum dwell before the navigation view replaces them.
  <!-- cap: route-calculation-feedback#A notice the navigation view replaces stays visible for a minimum dwell -->
- **A route calculation during navigation is** — Car map surface shows reroute progress while staying usable, with the route still drawn beneath.
  <!-- cap: route-calculation-feedback#A route calculation during navigation is drawn on the map surface -->
- **A superseded calculation never clears the** — A superseded route calculation no longer clears the state of the newer one.
  <!-- cap: route-calculation-feedback#A superseded calculation never clears the live calculation's state -->
- **Cancelling a calculation aborts it and** — Cancelling a route calculation aborts it, starts no navigation and releases location updates.
  <!-- cap: route-calculation-feedback#Cancelling a calculation aborts it and releases its resources -->
- **Car wait notice while a route** — Car shows a route-calculation notice only after a short delay, with destination and percentage.
  <!-- cap: route-calculation-feedback#Car wait notice while a route is being calculated -->
- **In flight route calculation is part** — All surfaces now see the same in-flight route calculation, destination and request token.
  <!-- cap: route-calculation-feedback#In-flight route calculation is part of the shared navigation state -->
- **One wait notice implementation on the** — The car display now uses one route-calculation wait notice; the old loading screen is removed.
  <!-- cap: route-calculation-feedback#One wait-notice implementation on the car display -->
- **Route calculation is measured without coordinates** — Route calculations record coordinate-free timing and outcome diagnostics.
  <!-- cap: route-calculation-feedback#Route calculation is measured without coordinates -->
- **Route calculation progress is exposed as** — Route calculation now exposes progress as 0–99 percent, never 100 before arrival.
  <!-- cap: route-calculation-feedback#Route calculation progress is exposed as a percentage -->
- **The car notice never outlives its** — The car calculation notice is replaced or removed whenever its calculation ends, and only one shows.
  <!-- cap: route-calculation-feedback#The car notice never outlives its calculation -->
- **Calculate route** — Route panel shows the progress percentage and names the failure reason and action on error.
  <!-- cap: route-panel-ui#Calculate route -->
- **Turn by turn instruction list** — Route summary now lists localized rows derived from route steps, and stays open in the route panel.
  <!-- cap: route-panel-ui#Turn-by-turn instruction list -->
- **Vehicle selector** — Vehicle selector now applies each vehicle's stored maximum speed to the routing profile.
  <!-- cap: route-panel-ui#Vehicle selector -->
- **Planning card content and its pinned** — Route planning card keeps session actions pinned and visible, even at large font scales.
  <!-- cap: route-planning-session#Planning card content and its pinned actions -->
- **Session lifetime and its only exits** — Route sessions now have a clear End action and end cleanly with no route left on the map.
  <!-- cap: route-planning-session#Session lifetime and its only exits -->
- **Scrollable step list** — Route summary dialog lists localized rows in order with each leg's own distance.
  <!-- cap: route-summary-dialog#Scrollable step list -->
- **A choice the data cannot express** — Avoidance choices change nothing when the map data does not record that property.
  <!-- cap: routing-avoidance#A choice the data cannot express changes nothing -->
- **Avoidance is a persisted per vehicle** — Avoid toll, ferry and unpaved-road choices persist across restarts, off by default.
  <!-- cap: routing-avoidance#Avoidance is a persisted per-vehicle-independent setting -->
- **One builder produces the profile every** — One profile builder applies avoidance and speed settings to every route calculation.
  <!-- cap: routing-avoidance#One builder produces the profile every calculation uses -->
- **The phone edits the choices and** — Avoidance switches live in phone settings and car routes follow the phone's choices.
  <!-- cap: routing-avoidance#The phone edits the choices and the car reads them -->
- **A database list that is still** — A route calculation that outruns the database open now says routing data is not loaded yet.
  <!-- cap: routing-failure-reporting#A database list that is still filling is reported as not loaded yet -->
- **A failed route calculation reports a** — Failed route calculations now report a specific reason, including which route end failed.
  <!-- cap: routing-failure-reporting#A failed route calculation reports a reason -->
- **A reason that concerns one end** — A failure at one end of the route now identifies the start or destination and nearest-road distance.
  <!-- cap: routing-failure-reporting#A reason that concerns one end of the route identifies that end -->
- **A reason whose cause the user** — Unusable or missing routing data now offers the map manager on phone; the car names the phone.
  <!-- cap: routing-failure-reporting#A reason whose cause the user can act on offers the action -->
- **Each reason is worded by the** — Route failure messages now come from each surface's localized resources, matching on phone and car.
  <!-- cap: routing-failure-reporting#Each reason is worded by the surface -->
- **A missing or unusable maximum speed** — Missing or out-of-range maximum speeds now fall back to the built-in vehicle profile.
  <!-- cap: routing-max-speed#A missing or unusable maximum speed falls back to the built-in profile -->
- **A per vehicle maximum speed is** — Per-vehicle maximum speeds now persist with defaults of 120, 15 and 5 km/h.
  <!-- cap: routing-max-speed#A per-vehicle maximum speed is a persisted setting -->
- **A speed change does not restart** — Changing the maximum speed applies to the next calculation or reroute, never the running one.
  <!-- cap: routing-max-speed#A speed change does not restart a calculation -->
- **Every calculation path carries the vehicle** — Every route calculation path now uses the stored maximum speed of its vehicle.
  <!-- cap: routing-max-speed#Every calculation path carries the vehicle's maximum speed -->
- **The setting is shared by the** — One stored maximum speed per vehicle is shared by phone and car.
  <!-- cap: routing-max-speed#The setting is shared by the phone and the car -->
- **Vehicle semantics of the maximum speed** — Car maximum speed caps road-type speeds; bicycle and pedestrian use it as a flat speed.
  <!-- cap: routing-max-speed#Vehicle semantics of the maximum speed -->
- **A departure from the planned route** — Voice guidance announces leaving the planned route once per departure, honoring the voice switch.
  <!-- cap: voice-guidance#A departure from the planned route is announced once -->
- **A GPS announcement is spoken only** — GPS voice announcements now wait for a state to hold, so flapping signals speak only once.
  <!-- cap: voice-guidance#A GPS announcement is spoken only after the state held -->
- **GPS announcements are one shared switch** — GPS announcements use one shared switch, off by default, editable from either surface.
  <!-- cap: voice-guidance#GPS announcements are one shared switch, off by default -->
- **Navigation speaks the native voice instruction** — Navigation now speaks native turn instructions through text-to-speech when voice is on.
  <!-- cap: voice-guidance#Navigation speaks the native voice instruction -->
- **The motorway manoeuvre names its signposted** — Spoken motorway instructions now name the signposted destination.
  <!-- cap: voice-guidance#The motorway manoeuvre names its signposted destination -->
- **The phone offers the car s** — Phone settings now include the car's voice-guidance switch, editable without a car session.
  <!-- cap: voice-guidance#The phone offers the car's own voice switch -->
- **The spoken GPS wording follows the** — Spoken GPS announcements follow the same rule on phone and car, ignoring the turn-voice switch.
  <!-- cap: voice-guidance#The spoken GPS wording follows the same rule on both surfaces -->
- **The voice switch is per surface** — Each surface now has its own persisted voice switch, on by default, and the phone can edit both.
  <!-- cap: voice-guidance#The voice switch is per surface, persisted and on by default -->

### Search & Destinations

- **Contact rows on the car stay** — Car details screen lists contact phone and website values as plain text and opens nothing from them.
  <!-- cap: auto-destination-details#Contact rows on the car stay non-actionable -->
- **Coordinate row uses the locale stable** — Coordinates on the car details screen always use a dot decimal separator, matching the phone and destination text.
  <!-- cap: auto-destination-details#Coordinate row uses the locale-stable format -->
- **The details input compares its resolved** — A resolved address compares by its content, so the same address no longer reads as a new value.
  <!-- cap: auto-destination-details#The details input compares its resolved address by content -->
- **A car POI result list can** — The car POI results screen gains a "Filter by name" row that prefills, applies the term and returns to the list.
  <!-- cap: auto-search#A car POI result list can be narrowed by name -->
- **A car POI row names its** — Car POI rows now show the operator or brand, e.g. "Supermarkt (REWE)", as the phone does.
  <!-- cap: auto-search#A car POI row names its operator or brand -->
- **Car and phone region scoping parity** — Car search scopes results by the current admin region exactly as the phone does, without showing the region name.
  <!-- cap: auto-search#Car and phone region scoping parity -->
- **Car region scope follows the car** — The car's search region is reused while the car stays put and re-resolved after you drive past the threshold.
  <!-- cap: auto-search#Car region scope follows the car's movement -->
- **Search as you type with debounce** — Car search runs as you type after a short pause, never for a single character, keeping the field text you typed.
  <!-- cap: auto-search#Search-as-you-type with debounce -->
- **Search result limit** — Car search shows at most 20 best-ranked results and asks the host how many rows a POI list can show.
  <!-- cap: auto-search#Search result limit -->
- **Search scoped by the car position** — Car search resolves the admin region around your position so a place named without its city still matches.
  <!-- cap: auto-search#Search scoped by the car position's admin region -->
- **The car search screen stops its** — Leaving the car search screen abandons its running search, so no late result refreshes the screen.
  <!-- cap: auto-search#The car search screen stops its own search when it leaves its started period -->
- **Transliterated name matching parity with phone** — Car search matches "ss" for "ß" and other transliterated spellings exactly as the phone does.
  <!-- cap: auto-search#Transliterated name matching parity with phone search -->
- **A repeated query text still runs** — Repeating a search from a recent chip, route field or shared location runs it again instead of showing nothing.
  <!-- cap: location-search#A repeated query text still runs the search -->
- **Result item display** — Results show label and region; duplicates add type, postal area and region, and perfect matches are marked.
  <!-- cap: location-search#Result item display -->
  <!-- cap: precise-location-results#Disambiguation fields on duplicate results -->
- **Disambiguation fields use existing data only** — Duplicate-result details come from data already in the map, with no new native calls.
  <!-- cap: precise-location-results#Disambiguation fields use existing data only -->
- **Search result row type artwork keeps** — Search result icons keep the colours of their map type artwork instead of being tinted.
  <!-- cap: location-search#Search result row type artwork keeps its own colours -->
- **Search suggestions follow the newest query** — Typing a newer query stops the older search, and a one-character query empties the results.
  <!-- cap: location-search#Search suggestions follow the newest query text -->
- **A name filter narrows a POI** — POIs mode has a name filter that matches name, operator or brand and narrows the list without a new search.
  <!-- cap: poi-search#A name filter narrows a POI result list -->
  <!-- cap: search-dialog#POIs mode offers a name filter beside category and radius -->
- **A filtered search asks for a** — A name-filtered POI search asks for a candidate set, so matches past the display limit are found.
  <!-- cap: poi-search#A filtered search asks for a candidate set, not a page -->
- **A POI search keeps its own** — A POI search keeps its own slot, survives other searches and stops when you leave the POI view.
  <!-- cap: poi-search#A POI search keeps its own slot and is abandoned when its view is left -->
- **Embedded result map fit never clips** — The embedded POI results map now fits every result and your position, leaving the main map unchanged.
  <!-- cap: poi-search#Embedded result map fit never clips a result -->
- **Contacts mode** — Contacts mode lists only people with a postal address and filters them as you type; clearing restores all.
  <!-- cap: search-dialog#Contacts mode -->
- **Leaving Places mode abandons its search** — Closing the phone search dialog, or switching from Places to POIs, stops the running places search.
  <!-- cap: search-dialog#Leaving Places mode abandons its search -->
- **Free text candidate budget counts kept** — A scoped free-text search now returns the requested candidate count even when refused hits come first.
  <!-- cap: search-free-text#Free-text candidate budget counts kept candidates -->
- **Free text results without garbage entries** — Free-text search omits unresolvable, zero-coordinate, corrupt and padding entries instead of showing them.
  <!-- cap: search-free-text#Free-text results without garbage entries -->
- **Distance reference for ordering and display** — Without a GPS fix, distances use the map center, including the car's last drawn viewport, instead of none.
  <!-- cap: search-result-ranking#Distance reference for ordering and display -->

### Places & Objects on the Map

- **An unhandled contact link shows a** — Contact links that no installed app can open now show a brief hint and keep the details dialog open.
  <!-- cap: enhanced-details-sheet#An unhandled contact link shows a hint -->
- **Contact values are actionable** — Phone numbers and websites in a place's Contact section are now tappable and open the dialer or browser.
  <!-- cap: enhanced-details-sheet#Contact values are actionable -->
- **Current position on details mini map** — The details mini map now also shows your current position when a GPS fix is available.
  <!-- cap: enhanced-details-sheet#Current position on details mini map -->
- **The Type row shows the type** — The Type row now shows the place type's description instead of its technical identifier.
  <!-- cap: enhanced-details-sheet#The Type row shows the type's description -->
- **Current position marker palette and distinctness** — The mini map's current-position marker now uses its own colours, staying visible in dark mode.
  <!-- cap: mini-map#Current-position marker palette and distinctness -->
- **Optional current position marker** — The mini map now draws an optional current-position marker only when a position is known.
  <!-- cap: mini-map#Optional current-position marker -->
- **The mini map renders the resolved** — The mini map now follows the app's light or dark presentation and redraws when it changes.
  <!-- cap: mini-map#The mini map renders the resolved presentation's stylesheet variant -->

### Favorites & Saved Places

- **ListTemplate displays favorites** — The car Favorites screen lists your saved places and updates in place once they finish loading.
  <!-- cap: auto-favorites#ListTemplate displays favorites -->
- **The all favorites mode lists groups** — On the car screen, Favorites opens on one row per group in your phone's order, each showing its name and count.
  <!-- cap: auto-favorites#The all-favorites mode lists groups first -->
  <!-- cap: auto-favorites#Favorites grouped by category -->
- **AA place list follows the stored** — Reordering groups on the phone reorders the car's group rows in place.
  <!-- cap: auto-favorites#AA place list follows the stored group order -->
- **Starred favorites render as one ordered** — The car's starred level shows your starred favorites as one flat list in your stored order, without group headers.
  <!-- cap: auto-favorites#Starred favorites render as one ordered list -->
- **A resolved store s state is** — The car Favorites screen shows your saved places immediately when ready, loading only while it initialises.
  <!-- cap: auto-favorites#A resolved store's state is published without waiting for the hop -->
  <!-- cap: auto-favorites#The favourites list distinguishes a loading store from an empty one -->
- **The observation establishes the store it** — Opening the car Favorites screen loads your saved places itself, so they appear without leaving the screen.
  <!-- cap: auto-favorites#The observation establishes the store it reads -->
- **A failed resolution is retried once** — If the car screen cannot load your saved places, it shows unavailable with a Refresh action instead of loading forever.
  <!-- cap: auto-favorites#A failed resolution is retried once before the screen is told -->
  <!-- cap: auto-favorites#A store that cannot be observed is reported, not left loading -->
  <!-- cap: auto-favorites#A wait that publishes nothing is bounded and offers its own exit -->
- **Bounding box zoom calculation** — Selecting an area favorite now zooms so the whole area fits the screen, even when the map view is rotated.
  <!-- cap: fav-auto-zoom#Bounding box zoom calculation -->
- **Coordinate entry accepts either decimal separator** — The coordinate fields accept both `.` and `,` decimals, and prefilled coordinates can be saved unchanged.
  <!-- cap: fav-management-ui#Coordinate entry accepts either decimal separator -->
- **Favorite row offers a Move to** — Each favorite row now offers a "Move to group" action that also lets you create a new group on the spot.
  <!-- cap: fav-management-ui#Favorite row offers a "Move to group" action -->
- **Favorites management stays on the phone** — Moving favorites between groups stays on the phone; the car Favorites screen remains browse-only.
  <!-- cap: fav-management-ui#Favorites management stays on the phone -->
- **A favorite can be moved from** — A moved favorite keeps its name, coordinates, attributes and star, and stays in its new group after a restart.
  <!-- cap: fav-ordering#A favorite can be moved from one group into another -->
- **Move to group semantics for invalid** — A move into a group that already holds that name is refused, and out-of-range positions clamp to the nearest end.
  <!-- cap: fav-ordering#Move-to-group semantics for invalid or refused targets -->
- **Favorite position within a group is** — You can reorder favorites within a group, and the order is kept across restarts and shown on both surfaces.
  <!-- cap: fav-ordering#Favorite position within a group is user-defined -->
- **Reordering persists with a single write** — A reorder saves once; a failed save shows an error and leaves your list as it was.
  <!-- cap: fav-ordering#Reordering persists with a single write per committed move -->
  <!-- cap: starred-ordering#Reordering persists with a single write per committed move -->
- **Chip bar follows the stored starred** — The starred chip bar lists starred favorites in one order across all groups, each chip naming its group.
  <!-- cap: fav-starred-chip-bar#Chip bar follows the stored starred order -->
- **Chip bar supports drag and drop** — Hold and drag a starred chip to reorder it; tap still opens the route panel and swipe still scrolls the bar.
  <!-- cap: fav-starred-chip-bar#Chip bar supports drag-and-drop reordering -->
- **Starred favorites show filled star icon** — Starred favorites show a filled star, unstarred ones an outline.
  <!-- cap: fav-star#Starred favorites show filled star icon -->
- **Starring enters the favorite at the** — Starring a favorite adds it to the end of the starred order, and unstarring removes it.
  <!-- cap: fav-star#Starring enters the favorite at the end of the starred order -->
  <!-- cap: starred-ordering#Starring and unstarring change the starred order -->
- **Starred order is user defined and** — Starred favorites form one order spanning all groups that you can reorder, shown the same on phone and car.
  <!-- cap: starred-ordering#Starred order is user-defined and spans all groups -->
- **Other operations leave the starred order** — Reordering groups, renaming, adding, deleting or moving a favorite leaves your starred order alone.
  <!-- cap: starred-ordering#Other operations leave the starred order alone -->
- **Order is recovered from a file** — Existing favorites without a stored starred order get a defined one, keeping each starred favorite once.
  <!-- cap: starred-ordering#Order is recovered from a file that carries none -->
- **Move semantics for invalid or out** — Starred reordering rejects unknown or unstarred favorites and clamps out-of-range positions to the ends.
  <!-- cap: starred-ordering#Move semantics for invalid or out-of-range targets -->

### Offline Maps & Data

- **A repository is fetched over an** — Repository downloads now require HTTPS, and an http source is refused before any request is made.
  <!-- cap: basemap-download#A repository is fetched over an authenticated transport -->
- **Delete basemap** — You can now delete the installed basemap, which stops rendering and leaves regional maps usable.
  <!-- cap: basemap-download#Delete basemap -->
- **Download and extract basemap archive** — A repository source now installs the basemap from its version slot, verifying each file's size and CRC-32.
  <!-- cap: basemap-download#Download and extract basemap archive -->
- **Basemap state is published on the** — Basemap status now updates reliably on the main thread instead of from background workers.
  <!-- cap: basemap-ui#Basemap state is published on the main dispatcher -->
- **Indicate basemap status in map view** — The map view no longer shows a basemap status indicator; the basemap renders silently.
  <!-- cap: basemap-ui#Indicate basemap status in map view -->
- **Provide basemap download update control** — The map manager now offers a Download Basemap or Update Basemap control when the source has one.
  <!-- cap: basemap-ui#Provide basemap download/update control -->
- **Provide basemap download update control** — During a basemap transfer, the basemap section collapses and full progress appears in Active downloads.
  <!-- cap: basemap-ui#Provide basemap download/update control -->
- **Report a basemap this build cannot** — The map manager now flags an installed basemap with a data format this build cannot read and names the fix.
  <!-- cap: basemap-ui#Report a basemap this build cannot read -->
- **Basemap section in map manager screen** — Basemap status and controls now sit directly in the map manager, with errors and retry shown inline.
  <!-- cap: map-download-ui#Basemap section in map manager screen -->
- **Installed maps name their source** — Installed maps now show which source each came from, built-in provider or repository.
  <!-- cap: map-download-ui#Installed maps name their source -->
- **Provider selection and refresh** — The provider row is now a source selector for karry.cz or a repository URL, with a test action.
  <!-- cap: map-download-ui#Provider selection and refresh -->
- **Provider selection and refresh** — The repository URL field remembers the last URL per source, and Refresh fetches the region index from it.
  <!-- cap: map-download-ui#Provider selection and refresh -->
- **Section ordering** — Map manager sections now appear in a fixed order, with empty sections omitted.
  <!-- cap: map-download-ui#Section ordering -->
- **An unencrypted repository source is marked** — An http repository URL is now marked unencrypted, without blocking testing, selection or downloads.
  <!-- cap: map-source-selection#An unencrypted repository source is marked as such -->
- **A repository base URL is normalised** — Whitespace in a repository URL is now ignored when testing, requesting and saving the source.
  <!-- cap: map-source-selection#A repository base URL is normalised before it is used -->
- **A source switch unregisters reloads and** — A source switch now drops deleted maps from the list and stops rendering a deleted basemap immediately.
  <!-- cap: map-source-selection#A source switch unregisters, reloads and records what it deletes -->
- **Base URL of the repository source** — Testing a repository URL now reports success with region and leaf counts, or the failure reason.
  <!-- cap: map-source-selection#Base URL of the repository source is validated before use -->
- **Installed map data records the source** — Every installed map now records its source; older maps without a marker count as built-in provider maps.
  <!-- cap: map-source-selection#Installed map data records the source it came from -->
- **Map source is a registered persisted** — The chosen map source now persists across restarts and falls back to the built-in provider if unusable.
  <!-- cap: map-source-selection#Map source is a registered, persisted choice -->
- **Switching source is gated by a** — Switching map source now asks before deleting, naming the number of maps and their total size.
  <!-- cap: map-source-selection#Switching source is gated by a confirmation naming what will be deleted -->
- **The repository URL field is presented** — The repository URL field now shows the expected format and uses URL input, avoiding auto-capitalisation.
  <!-- cap: map-source-selection#The repository URL field is presented as URL input with its format shown -->
- **An installed database that predates the** — The map manager now names installed maps whose data predates the app's stylesheet and offers the replacement.
  <!-- cap: map-updates#An installed database that predates the shipped stylesheet is reported -->
- **An installed repository database is compared** — Repository maps are now compared with their own version slot, and an unpublished slot is shown as no longer offered.
  <!-- cap: map-updates#An installed repository database is compared with its own version slot -->
- **An installed update is rendered without** — Updated maps and basemaps now render immediately, keeping the map's source and viewport, without an app restart.
  <!-- cap: map-updates#An installed update is rendered without an app restart -->
- **An update replaces the installation only** — Updates now replace an installation only after the transfer completes and verifies; the installed map stays usable.
  <!-- cap: map-updates#An update replaces the installation only when it is complete -->
- **An update that cannot be installed** — A failed update is now reported on its own item's row, leaving the existing installation unchanged.
  <!-- cap: map-updates#An update that cannot be installed is reported for its own item -->
- **Data left by an interrupted update** — Leftover data from an interrupted update is now recognised and never offered as an update or a map.
  <!-- cap: map-updates#Data left by an interrupted update is recognised, not mistaken for a map -->
- **Each compared item carries one update** — Each installed map now carries one update state: up to date, update available, no longer offered, or unknown.
  <!-- cap: map-updates#Each compared item carries one update state -->
- **Leftover staging data is removed on** — Leftover update staging data is removed at app start, but left alone during a manual check.
  <!-- cap: map-updates#Leftover staging data is removed on the app-start path only -->
- **Staging data is never opened or** — Staging and backup directories left by updates are never opened or listed as maps.
  <!-- cap: map-updates#Staging data is never opened or listed as a map -->
- **The app checks for newer repository** — The app now checks for newer repository map data once a day in the background at startup.
  <!-- cap: map-updates#The app checks for newer repository map data once a day -->
- **The check covers the active repository** — Update checks now cover only the active repository source; built-in provider maps report no update state.
  <!-- cap: map-updates#The check covers the active repository source only -->
- **The check result survives a restart** — The last update check result and time now survive an app restart without probing again.
  <!-- cap: map-updates#The check result survives a restart -->
- **The updates section belongs to the** — The map manager now shows an Updates section for repository sources, stating when the last check ran.
  <!-- cap: map-updates#The updates section belongs to the repository source -->
- **The updates section lists what can** — The Updates section now lists every updatable item with its name, download size and update action.
  <!-- cap: map-updates#The updates section lists what can be updated -->
- **The updates section lists what can** — The Updates section now offers one action to update every listed item.
  <!-- cap: map-updates#The updates section lists what can be updated -->
- **The updates surface is the phone** — Update controls are now offered on the phone only; the car map keeps rendering installed maps without updates.
  <!-- cap: map-updates#The updates surface is the phone's -->
- **The user can run the check** — The map manager now has a control to run the update check on demand and see its result.
  <!-- cap: map-updates#The user can run the check on demand -->
- **Updating every listed item is a** — Updating all listed items now runs one at a time, each cancellable, and one failure does not stop the rest.
  <!-- cap: map-updates#Updating every listed item is a queue -->

### Map Appearance

- **Android Auto template chrome is host** — Car menus, dialogs and banners follow the host display theme, not the app's dark mode.
  <!-- cap: dark-mode#Android Auto template chrome is host-owned and host-themed -->
- **A user change outranks an in** — A dark-mode or sensitivity change made during settings load survives and is not overwritten.
  <!-- cap: dark-mode#A user change outranks an in-flight settings read -->
- **The window before the first frame** — The start window is dark in night mode, matching the splash and first frame instead of flashing light.
  <!-- cap: dark-mode#The window before the first frame carries the presentation -->
- **Which app drawn elements stay visible** — In dark mode only the vehicle marker and active route stay bright; other overlays dim to dark tones.
  <!-- cap: dark-mode#Which app-drawn elements stay visible in dark presentation -->
- **A style switch loads the stylesheet** — A style switch loads the stylesheet once, applying current flags such as day/night in that load.
  <!-- cap: map-styles#A style switch loads the stylesheet set once -->
- **Car surface follows the shared preference** — The car map follows the phone's icon-or-symbol preference and offers no control of its own.
  <!-- cap: map-styles#Car surface follows the shared preference without a control -->
- **Icon versus symbol preference is a** — Icon versus symbol rendering is a persisted phone setting, keeping icons by default.
  <!-- cap: map-styles#Icon-versus-symbol preference is a persisted phone setting -->
- **Only route capable styles are selectable** — Only styles that can draw the route are offered: cycle, standard and winter-sports.
  <!-- cap: map-styles#Only route-capable styles are selectable -->
- **Phone control for the preference** — Phone map options show an icon-versus-symbol control next to the style picker with its state.
  <!-- cap: map-styles#Phone control for the preference -->
- **Preference decides which rendering is drawn** — With symbols enabled, objects offering both a symbol and an icon draw the symbol; icons keep precedence otherwise.
  <!-- cap: map-styles#Preference decides which rendering is drawn when both exist -->
- **Preference is applied at start and** — The rendering preference applies at startup, and changing it re-renders live while discarding old tiles.
  <!-- cap: map-styles#Preference is applied at start and on change -->
- **Style load failure is visible on** — Style load failures show the same non-blocking message on phone and car while guidance continues.
  <!-- cap: map-styles#Style load failure is visible on both surfaces -->
- **All bundled styles are selectable** — No longer available: selecting map styles that cannot draw the active route.
  <!-- cap: map-styles#All bundled styles are selectable -->

### Map Interaction & Controls

- **Free driving entered from map menu** — Android Auto's map menu has a "Free driving" entry that opens a full-screen map with no destination.
  <!-- cap: auto/free-driving#Free driving entered from map menu -->
- **Compass rose follows the resolved surface** — On Android Auto the compass rose uses the same day or night palette as the map it is drawn on, in navigation and free driving.
  <!-- cap: auto-map-layout#Compass rose follows the resolved surface presentation -->
- **Content box acts as the app** — The Android Auto map's content box is the app menu: free driving, favorites, POI search, search history, diagnostics and about.
  <!-- cap: auto-map-layout#Content box acts as the app menu -->
- **The route calculation strip has one** — On Android Auto the route-calculation strip sits at the top, clear of the compass, speed, limit sign and attribution.
  <!-- cap: auto-map-layout#The route-calculation strip has one place on the navigation surface -->
- **Auto zoom speed source per surface** — Auto-zoom on the phone free-drive uses your own GPS speed; route guidance and the car use the navigation engine's speed.
  <!-- cap: auto-speed-zoom#Auto-zoom speed source per surface -->
- **Entry transition is bounded in time** — Auto-zoom's entry transition is bounded in time and renders, keeps the map gliding, and re-targets on a speed change.
  <!-- cap: auto-speed-zoom#Entry transition is bounded in time and render requests -->
- **Back gesture closes topmost sheet or** — Back gesture closes the topmost sheet or dialog (favorites, search, details, settings) and leaves the map visible.
  <!-- cap: back-gesture#Back gesture closes topmost sheet or dialog -->
- **Compass colors follow the resolved day** — The compass button draws needle, label, rim and fill from one day/night palette with at least 4.5:1 contrast in both.
  <!-- cap: compass-button#Compass colors follow the resolved day/night presentation -->
- **Compass needle stroke is density independent** — The compass needle's stroke keeps the same visual width in dp on every screen density.
  <!-- cap: compass-button#Compass needle stroke is density-independent -->
- **Location options button** — The location options button opens a full-width quick settings sheet and stays reachable in the navigation widget column.
  <!-- cap: location-options-ui#Location options button -->
  <!-- cap: location-options-ui#Sheet reachable during navigation -->
- **The car exposes no maximum speed** — The car has no editor for vehicle maximum speed; it reads the value stored on the phone.
  <!-- cap: location-options-ui#The car exposes no maximum speed control -->
- **The long press timeout is a** — Map long-press timing is a persisted setting: 500 ms by default, adjustable in 50 ms steps between 250 and 1000 ms.
  <!-- cap: map-long-press-timeout#The long-press timeout is a persisted setting -->
- **The long press timeout is a** — Long presses are judged against the configured duration, falling back to the platform's long-press timeout.
  <!-- cap: map-long-press-timeout#The long-press timeout is a configuration, not a literal -->
- **Menu entries with leading icons** — The map menu lists Download Maps, Favorites, Search, Settings and About, each with a leading Material icon.
  <!-- cap: map-menu#Menu entries with leading icons -->
- **Browse re center** — In browse mode the re-center button appears only when the map drifts from your GPS position, then centers the map and hides.
  <!-- cap: map-modes#Browse re-center -->
- **A double tap steps one level** — Double tap zooms in one whole level at the tapped point, keeping that point fixed under your finger through the eased zoom.
  <!-- cap: smooth-zoom#A double tap steps one level at its own point -->
  <!-- cap: smooth-zoom#Double tap is the map's second discrete zoom-in input -->
- **Zoom animation never exposes uncovered map** — A zoom animation keeps the whole surface covered, never showing uncovered background.
  <!-- cap: smooth-zoom#Zoom animation never exposes uncovered map area -->
- **The render pin lives only as** — Magnification is pinned only while a zoom walk is pending, so a later fit, preset or re-center renders at its own level.
  <!-- cap: smooth-zoom#The render pin lives only as long as the walk -->
- **Save viewport state** — Map viewport center and magnification save per map database on pause or stop and load again on start.
  <!-- cap: viewport-persist#Save viewport state -->
  <!-- cap: viewport-persist#Load viewport state -->
- **Overspeed warning delta control** — No longer available: overspeed warning delta control.
  <!-- cap: location-options-ui#Overspeed warning delta control -->
- **Vehicle anchor position controls** — No longer available: vehicle anchor position controls.
  <!-- cap: location-options-ui#Vehicle anchor position controls -->

### Driving, Position & Speed

- **Correction easing** — The map glides smoothly toward each GPS fix instead of jumping when the prediction drifts.
  <!-- cap: smooth-follow#Correction easing -->
  <!-- cap: auto-smooth-follow#Correction easing -->
- **Shared follow bounds on the car** — Android Auto follows with the same bounded easing, and a stale position no longer looks like a stop.
  <!-- cap: auto-smooth-follow#Shared follow bounds on the car surface -->
  <!-- cap: smooth-follow#Stop decision against a current base -->
- **Single resolved anchor in the AA** — The Android Auto marker and map now stay aligned with side anchor presets beside the host's pane.
  <!-- cap: auto-smooth-follow#Single resolved anchor in the AA follow blit -->
- **Re evaluation stays off the main** — GPS accuracy status now updates when a fix ages out or location is turned off.
  <!-- cap: gps-fix-quality#Re-evaluation stays off the main dispatcher while the quality is unchanged -->
- **Accuracy circle follows the resolved presentation** — The accuracy circle now follows dark mode and looks the same on phone and car.
  <!-- cap: gps-location-marker#Accuracy circle follows the resolved presentation -->
- **Marker glides between fixes** — The vehicle marker glides between fixes instead of jumping from fix to fix, and holds at a stop.
  <!-- cap: gps-location-marker#Marker glides between fixes -->
- **Marker position tracks map viewport** — An off-screen vehicle shows one edge cue that stays clear of the side controls.
  <!-- cap: gps-location-marker#Marker position tracks map viewport -->
- **A band the follow anchor reads** — The route-planning card no longer moves the follow anchor while free driving, only while navigating.
  <!-- cap: smooth-follow#A band the follow anchor reads is one the surface composes while following -->
- **A frame from the previous orientation** — Rotating the phone during a followed drive no longer breaks the map display offset.
  <!-- cap: smooth-follow#A frame from the previous orientation yields a zero offset instead of an error -->
  <!-- cap: smooth-follow#Non-negative overrun margin -->
- **Follow frame refresh before the overrun** — The map now refreshes before the follow offset reaches its overrun margin, so it clamps less often.
  <!-- cap: smooth-follow#Follow frame refresh before the overrun margin is exhausted -->
- **Single resolved anchor across render blit** — The vehicle marker now stays on the road with anchor presets instead of sitting ahead of the road.
  <!-- cap: smooth-follow#Single resolved anchor across render, blit and marker -->
  <!-- cap: smooth-follow#The follow blit offset is computed by one seam that owns the anchor -->
- **Vehicle position anchor in follow mode** — Right-edge anchors now stay clear of the side control column even after returning from a car session.
  <!-- cap: smooth-follow#Vehicle position anchor in follow mode -->

### Sharing & Handoff

- **Deep link activity forwards to phone** — Shared links, coordinates, and addresses open in NaviVeylin, keeping any place-name hint the share carried.
  <!-- cap: auto-deep-links#Deep-link activity forwards to phone app -->
- **Deep link parsed into a destination** — Shared links are parsed for coordinates or search text across Google, OSM, Apple, Waze, and short links.
  <!-- cap: auto-deep-links#Deep link parsed into a destination -->
- **A map link with no coordinate** — A shared map link with no coordinate searches for the place name it carries instead of its link text.
  <!-- cap: share/location-receiving#A map link with no coordinate falls back to its place name -->
- **An unreadable shared map link is** — A shared map link that cannot be read shows a hint and runs no search.
  <!-- cap: share/location-receiving#An unreadable shared map link is reported, never searched -->
- **Shared address triggers search** — Sharing an address or place name without a coordinate runs a location search for that text.
  <!-- cap: share/location-receiving#Shared address triggers search -->
- **Shared coordinate disambiguated through candidate picker** — A shared coordinate opens a candidate picker of nearby objects, ranked by any shared place name, before the details sheet.
  <!-- cap: share/location-receiving#Shared coordinate disambiguated through candidate picker -->
- **Shared map link is read for** — A shared map link is read for its coordinate, preferring the place pin over the viewport center and keeping the place name.
  <!-- cap: share/location-receiving#Shared map link is read for its coordinate -->

### In Your Car

- **The lifecycle callbacks select matching presence** — The phone's "on the car screen" indication now follows the car session starting and ending.
  <!-- cap: car-session-presence#The lifecycle callbacks select matching presence-publish directions -->
- **The signal never claims a session** — The phone no longer keeps a stale "on the car screen" indication after a crash or a session ending in the background.
  <!-- cap: car-session-presence#The signal never claims a session that is gone -->

### Device Fit & Accessibility

- **Keep screen on toggle in location** — The "Keep screen on" switch stays visible in the Karte settings topic at all times.
  <!-- cap: always-on-display#Keep screen on toggle in location options -->

- **A failure from native code is** — Failures from native code now appear in your device language rather than as native English text.
  <!-- cap: i18n-l10n#A failure from native code is worded by the surface -->

- **An object type is shown by** — Object types now show their description in the device language, e.g. "Hotel" instead of "tourism_hotel".
  <!-- cap: i18n-l10n#An object type is shown by its description, in the device language -->

- **Log and diagnostic numbers are locale** — Diagnostic numbers print with a fixed decimal point; displayed distances keep your locale's formatting.
  <!-- cap: i18n-l10n#Log and diagnostic numbers are locale-independent -->

- **Native description labels are localized at** — Details dialog headers and labels such as "Contact" and "Lanes" are translated into German on German devices.
  <!-- cap: i18n-l10n#Native description labels are localized at the frontend -->

- **Native generated navigation text is localized** — Turn-by-turn guidance is now built in the app in your device language, on phone and Android Auto alike.
  <!-- cap: i18n-l10n#Native-generated navigation text is localized at the frontend -->

- **RTL readiness** — Right-to-left layout support is kept so future RTL languages need no layout rework.
  <!-- cap: i18n-l10n#RTL readiness -->

- **The scan covers display text assigned** — More displayed text positions are now checked to resolve to localized string resources instead of hardcoded English.
  <!-- cap: i18n-l10n#The scan covers display text assigned to a rendered field -->

- **All native instruction kinds are covered** — Start, arrival, roundabout and motorway cues all have localized wording now.
  <!-- cap: turn-instruction-localization#All native instruction kinds are covered -->

- **A motorway manoeuvre names the signposted** — Motorway entry, change and leave cues now include the signposted destination, e.g. "A8 Richtung München".
  <!-- cap: turn-instruction-localization#A motorway manoeuvre names the signposted destination -->

- **Instruction text is rebuilt from structured** — Instruction text is now rebuilt from the route step's structured fields instead of native description strings.
  <!-- cap: turn-instruction-localization#Instruction text is rebuilt from structured fields -->

- **Route analysis rows are localized from** — Route analysis rows and their icons now follow the step model in your device language.
  <!-- cap: turn-instruction-localization#Route analysis rows are localized from the step model -->

- **Shared resources for phone and Auto** — Phone and Android Auto now read turn instructions from shared resources, so wording matches in every locale.
  <!-- cap: turn-instruction-localization#Shared resources for phone and Auto -->

- **The car compact wording is a** — Android Auto now uses its own compact wording, e.g. "A8 → München" and "Exit 3", beside the phone's text.
  <!-- cap: turn-instruction-localization#The car compact wording is a separate `:core` resource set -->

- **Fallback to native text** — No longer available: fallback to native English instruction text when a manoeuvre has no localized wording.
  <!-- cap: turn-instruction-localization#Fallback to native text -->

### Settings, Data & Legal

- **License list is not surfaced in** — Car about screen shows app name, version and map attribution, but no dependency license list.
  <!-- cap: about-dialog#License list is not surfaced in the car app -->
- **Dark mode preference applies to car** — Dark mode On, Off or Automatic now drives the car map and re-renders live without restart.
  <!-- cap: auto/preferences#Dark mode preference applies to car rendering -->
- **Preferences editable from car** — Car preferences are editable: a row with several values opens its options, a switch flips and saves.
  <!-- cap: auto/preferences#Preferences editable from car -->
- **The car offers the announcement switches** — Car Preferences now has Voice guidance and GPS announcements rows, each flipping and persisting.
  <!-- cap: auto/preferences#The car offers the announcement switches -->
- **The car s preferences are grouped** — Car Preferences is now a list of topics, one row list per screen, named as on the phone.
  <!-- cap: auto/preferences#The car's preferences are grouped into sub-screens -->
- **A user orientation choice outranks an** — An orientation picked while start-up settings load is no longer overwritten when that read finishes.
  <!-- cap: compass-settings#A user orientation choice outranks an in-flight settings read -->
- **Orientation settings persisted** — Free-form and navigation orientations persist across restarts; defaults are north-up and follow direction.
  <!-- cap: compass-settings#Orientation settings persisted -->
- **Per mode orientation setting** — Free-form and navigation each choose North always up or Follow direction, synced across surfaces.
  <!-- cap: compass-settings#Per-mode orientation setting -->
- **A change applies immediately and persists** — Every settings change applies to the map at once and is saved with no save action.
  <!-- cap: settings-surface#A change applies immediately and persists -->
- **A finite value set is presented** — Settings with a few values list them with the current one marked; map style opens its own picker.
  <!-- cap: settings-surface#A finite value set is presented as options, never only by cycling -->
- **A numeric range is a slider** — Speeds use sliders showing current value and endpoints: overspeed 0 to 30, top speeds 30 to 160 km/h.
  <!-- cap: settings-surface#A numeric range is a slider with labelled endpoints -->
- **A superseded document is never published** — A setting changed while start-up settings load is applied once and saved, never overwritten.
  <!-- cap: settings-surface#A superseded document is never published -->
- **A switch toggles from its whole** — Tapping anywhere on a switch row flips it and saves the new value.
  <!-- cap: settings-surface#A switch toggles from its whole row -->
- **A topic page groups its rows** — Topic pages group rows under section titles and hide sections that do not currently apply.
  <!-- cap: settings-surface#A topic page groups its rows under section titles -->
- **Every persisted phone setting is editable** — Every phone setting is editable, once, in its topic, regardless of the current map state.
  <!-- cap: settings-surface#Every persisted phone setting is editable from the surface -->
- **Every topic the root offers opens** — The settings root lists no topic whose page would be empty.
  <!-- cap: settings-surface#Every topic the root offers opens onto a row -->
- **The phone edits the settings Android** — The phone can set the car's voice guidance and anchors, showing when they inherit the phone.
  <!-- cap: settings-surface#The phone edits the settings Android Auto owns -->
- **The quick sheet holds only the** — The quick sheet keeps only auto-zoom and orientation plus a row opening the settings surface.
  <!-- cap: settings-surface#The quick sheet holds only the current mode's live controls -->
- **The settings surface is a full** — Settings opens as a full-height overlay inside the map; the map, follow state and route keep going.
  <!-- cap: settings-surface#The settings surface is a full-height overlay inside the map screen -->
- **The surface is one column at** — The settings surface stays one scrolling column on phone, foldable and tablet widths.
  <!-- cap: settings-surface#The surface is one column at every window size -->
- **The surface opens at the root** — Settings opens on the topic list; back steps to the root and then to the unchanged map.
  <!-- cap: settings-surface#The surface opens at the root and dismisses to the map -->
- **Three entry points one surface at** — Reachable from the map menu, the start-screen menu and the quick sheet, never two at once.
  <!-- cap: settings-surface#Three entry points, one surface at a time -->

