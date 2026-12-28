<!-- cachekey: 4dfdb9d382dbfb43e0509dd274c3304e671190b8384ebfac77fd69928d5a86d9 area: map-interaction -->
- **Pinch and zoom without a jump** — Pinch, double-tap or tap a zoom button and the map eases to the new level instead of snapping, with the point under your finger (or the vehicle you follow) fixed every frame while the current view stays until the new frame lands. Zooming again mid-way will reverse it smoothly, and no frame shows bare background.
  <!-- cap: adaptive-zoom#Render timing metrics -->
  <!-- cap: adaptive-zoom#Zoom placeholder from scaled buffer -->
  <!-- cap: smooth-zoom#A double tap steps one level at its own point -->
  <!-- cap: smooth-zoom#Animation continues until native render completes -->
  <!-- cap: smooth-zoom#Double tap is the map's second discrete zoom-in input -->
  <!-- cap: smooth-zoom#Eased zoom animation on discrete zoom input -->
  <!-- cap: smooth-zoom#Geographic anchor stays fixed during zoom animation -->
  <!-- cap: smooth-zoom#Retracking on rapid zoom input -->
  <!-- cap: smooth-zoom#The render pin lives only as long as the walk -->
  <!-- cap: smooth-zoom#Viewport records final magnification -->
  <!-- cap: smooth-zoom#Zoom animation composes with follow mode -->
  <!-- cap: smooth-zoom#Zoom animation never exposes uncovered map area -->
  <!-- cap: zoom-transition-scaling#Native render replaces placeholder at exact target magnification -->
  <!-- cap: zoom-transition-scaling#Placeholder origin matches geographic anchor -->
  <!-- cap: zoom-transition-scaling#Zoom placeholder uses continuous scale factor -->
