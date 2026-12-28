<!-- cachekey: f2afc5d91168226483768df0ad6b2c92c46df1304c20c3ebe814770bac9f2866 area: car-only -->
- **The same app in your car** — Android Automotive OS head units start the car experience, while Android Auto projection remains in your phone app: one app in two bundles. A live car session does not disable your phone: it remains usable and shows that navigation is presented on the car screen; the indication clears when the session ends.
  <!-- cap: android-automotive-os#AAOS launch entry point -->
  <!-- cap: android-automotive-os#Android Auto projection declarations intact in the mobile build -->
  <!-- cap: android-automotive-os#Automotive hardware feature declaration -->
  <!-- cap: android-automotive-os#Automotive template host metadata -->
  <!-- cap: android-automotive-os#Distribution as separate bundle -->
  <!-- cap: car-session-presence#A live car session is observable in the process -->
  <!-- cap: car-session-presence#The lifecycle callbacks select matching presence-publish directions -->
  <!-- cap: car-session-presence#The phone is informed, not disabled -->
  <!-- cap: car-session-presence#The signal never claims a session that is gone -->

- **Guidance on the car display** — The next turn and the one after, the lane to take, your street, the route and its remaining decisions, the time and distance left, and the speed limit appear on the car display. Pan or zoom as you drive, let the compass rose point to true north, and end navigation from the rail widget or cluster hint.
  <!-- cap: auto-map-destination-picker#Candidate picker on car map selection -->
  <!-- cap: auto-map-layout#Anchor selection survives immediate dismissal -->
  <!-- cap: auto-map-layout#Anchor settings reflect the persisted value on re-visibility -->
  <!-- cap: auto-map-layout#Compass rose follows the resolved surface presentation -->
  <!-- cap: auto-map-layout#Compass rose north pointer direction -->
  <!-- cap: auto-map-layout#Content box acts as the app menu -->
  <!-- cap: auto-map-layout#Settings dialog reachable while driving -->
  <!-- cap: auto-map-layout#Speed-limit indicator during navigation -->
  <!-- cap: auto-map-layout#The route-calculation strip has one place on the navigation surface -->
  <!-- cap: auto-map-layout#Visualisation controls -->
  <!-- cap: auto-navigation-hints#An instruction names what the manoeuvre passes -->
  <!-- cap: auto-navigation-hints#Car hint content -->
  <!-- cap: auto-navigation-hints#End navigation from the car hint -->
  <!-- cap: auto-navigation-hints#Hint teardown without host connection -->
  <!-- cap: auto-navigation-hints#No car surface for free driving -->
  <!-- cap: auto-navigation-hints#Notification importance per surface -->
  <!-- cap: auto-navigation-hints#The car hint carries the signposted destination in its compact title -->
  <!-- cap: auto-navigation-hints#Trip metadata for cluster and heads-up display -->
  <!-- cap: auto-navigation-hints#Trip publishing cadence -->
  <!-- cap: auto-navigation-hints#Turn hints in the car rail widget -->
  <!-- cap: auto-navigation-hints#Turn-by-turn notification contract while navigating -->
  <!-- cap: auto/navigation-view#A roundabout exit is identified by its ordinal -->
  <!-- cap: auto/navigation-view#Current and next step in host instruction panel -->
  <!-- cap: auto/navigation-view#Current street name shown during navigation -->
  <!-- cap: auto/navigation-view#Host-rendered lane guidance -->
  <!-- cap: auto/navigation-view#Leave navigation at any time -->
  <!-- cap: auto/navigation-view#Manual map panning during navigation -->
  <!-- cap: auto/navigation-view#Navigation ends when the car session ends after arrival -->
  <!-- cap: auto/navigation-view#Next turn maneuver in host instruction panel -->
  <!-- cap: auto/navigation-view#Reroute keeps the navigation view on screen -->
  <!-- cap: auto/navigation-view#Route description screen -->
  <!-- cap: auto/navigation-view#Route line on navigation map -->
  <!-- cap: auto/navigation-view#Routing anchor applies when the setting changes during navigation -->
  <!-- cap: auto/navigation-view#Smooth follow-mode scrolling during navigation -->
  <!-- cap: auto/navigation-view#Speed-driven auto-zoom during navigation -->
  <!-- cap: auto/navigation-view#The car step keeps only what its icon cannot say -->
  <!-- cap: auto/navigation-view#The car's navigation view offers a way to change the destination and to end the session -->
  <!-- cap: auto/navigation-view#The instruction cue carries the whole instruction -->
  <!-- cap: auto/navigation-view#Time and distance to destination -->
  <!-- cap: auto/navigation-view#Vehicle anchor during navigation -->

- **Find a destination from the car** — Start typing a name, a POI or a full address and results appear with distance, a heart for favorites and a mark for a perfect match. Select a result for details with a map preview, then navigate, add it to favorites, or select from your grouped favorites.
  <!-- cap: auto-destination-details#Contact rows on the car stay non-actionable -->
  <!-- cap: auto-destination-details#Coordinate row uses the locale-stable format -->
  <!-- cap: auto-destination-details#Destination identity retained during navigation -->
  <!-- cap: auto-destination-details#Details actions visually marked -->
  <!-- cap: auto-destination-details#Details screen shown before navigation starts -->
  <!-- cap: auto-destination-details#Favorite management on details screen -->
  <!-- cap: auto-destination-details#Navigation starts from the details screen -->
  <!-- cap: auto-destination-details#The details input compares its resolved address by content -->
  <!-- cap: auto-favorites#A failed resolution is retried once before the screen is told -->
  <!-- cap: auto-favorites#A resolved store's state is published without waiting for the hop -->
  <!-- cap: auto-favorites#A store that cannot be observed is reported, not left loading -->
  <!-- cap: auto-favorites#A wait that publishes nothing is bounded and offers its own exit -->
  <!-- cap: auto-favorites#AA place list follows the stored group order -->
  <!-- cap: auto-favorites#AA place list reflects the stored favorite order -->
  <!-- cap: auto-favorites#Favorite add/remove from details screen -->
  <!-- cap: auto-favorites#Favorite displays name and address -->
  <!-- cap: auto-favorites#Favorite selection triggers destination picker -->
  <!-- cap: auto-favorites#Favorites grouped by category -->
  <!-- cap: auto-favorites#ListTemplate displays favorites -->
  <!-- cap: auto-favorites#Starred favorites render as one ordered list -->
  <!-- cap: auto-favorites#The all-favorites mode lists groups first -->
  <!-- cap: auto-favorites#The favourites list distinguishes a loading store from an empty one -->
  <!-- cap: auto-favorites#The observation establishes the store it reads -->
  <!-- cap: auto-search#A car POI result list can be narrowed by name -->
  <!-- cap: auto-search#A car POI row names its operator or brand -->
  <!-- cap: auto-search#Car and phone region scoping parity -->
  <!-- cap: auto-search#Car region scope follows the car's movement -->
  <!-- cap: auto-search#Favorite hits in search results -->
  <!-- cap: auto-search#Full formatted address resolution on car screen -->
  <!-- cap: auto-search#Search result limit -->
  <!-- cap: auto-search#Search result selection triggers destination picker -->
  <!-- cap: auto-search#Search results displayed as list -->
  <!-- cap: auto-search#Search scoped by the car position's admin region -->
  <!-- cap: auto-search#Search-as-you-type with debounce -->
  <!-- cap: auto-search#SearchTemplate displayed on car screen -->
  <!-- cap: auto-search#The car search screen stops its own search when it leaves its started period -->
  <!-- cap: auto-search#Transliterated name matching parity with phone search -->
  <!-- cap: auto-search-suggestions#Mode rows on empty query -->
  <!-- cap: auto-search-suggestions#No-results state keeps mode rows -->
  <!-- cap: auto-search-suggestions#Recent searches on empty query -->
  <!-- cap: auto-search-suggestions#Typing replaces suggestions -->
