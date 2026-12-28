package com.naviveylin.mapcanvas

import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.Log
import androidx.annotation.VisibleForTesting
import com.framstag.libosmscout.client.OSMScoutClient
import com.naviveylin.core.geometry.OverrunWindow
import com.naviveylin.core.geometry.ProjectionUtils
import com.naviveylin.core.platform.RenderBitmapPool
import com.naviveylin.settings.RenderMode
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.locks.ReentrantLock
import kotlin.concurrent.withLock
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.ln
import kotlin.math.roundToInt
import kotlin.math.sinh
import kotlin.math.tan
import com.naviveylin.mapstate.normalizeAngle

/**
 * Render pipeline with double buffering, debounce, sub-region blit, and tile cache.
 *
 * Ported from JavaScout's MapRenderer.java. Uses coroutine-safe Channel for
 * job queueing instead of wait/notify to avoid blocking the main thread.
 */
class MapRenderer(
    internal val client: OSMScoutClient,
    internal val dpi: Double,
    private val scope: CoroutineScope
) {
    init {
        // One line per renderer instance: the projection DPI is part of every render
        // request (spec: `render-projection-dpi`), so this names the value the phone
        // canvas is drawing with in logcat without per-frame noise.
        Log.d(TAG, "MapRenderer created: projection dpi=$dpi")
    }

    private val panDebounceMs = 50L
    private val zoomDebounceMs = 200L
    private val rotateDebounceMs = 50L
    internal val slowRenderThresholdMs = 500L

    // ---- Viewport state ----
    @Volatile var currentLat = DEFAULT_LATITUDE
    @Volatile var currentLon = DEFAULT_LONGITUDE
    @Volatile var currentMag = DEFAULT_MAGNIFICATION
    @Volatile var currentAngle = 0.0

    // ---- Render mode ----
    /**
     * Rendering strategy: TILES uses the geographic tile cache and renders only
     * missing tiles natively; DIRECT always renders the full viewport natively
     * (no tile cache). Read at job execution, so a switch applies at the next
     * render without touching queued jobs.
     */
    @Volatile var renderMode: RenderMode = RenderMode.TILES

    // ---- Canvas dimensions ----
    @Volatile var screenWidth = 0
    @Volatile var screenHeight = 0
    @Volatile var canvasOverrun = DEFAULT_CANVAS_OVERRUN

    // ---- Overlay data ----
    @Volatile private var favoriteLats: DoubleArray? = null
    @Volatile private var favoriteLons: DoubleArray? = null
    @Volatile private var searchSelectedLat = Double.NaN
    @Volatile private var searchSelectedLon = Double.NaN

    // ---- Route overlay data ----
    @Volatile private var routeLats: DoubleArray? = null
    @Volatile private var routeLons: DoubleArray? = null
    /** ARGB colour overriding the active route's fill; 0 keeps the stylesheet's own colour. */
    @Volatile private var routeColour: Int = 0
    @Volatile private var routeStartLat = Double.NaN
    @Volatile private var routeStartLon = Double.NaN
    @Volatile private var routeDestLat = Double.NaN
    @Volatile private var routeDestLon = Double.NaN

    // ---- GPS marker state (overlay input, snapshotted per render job) ----
    // Storage only: never drawn natively, never triggers renders. The marker
    // rides with each emitted frame so the overlay stays on the road of the
    // displayed bitmap (no lead/jump while frames lag the live fix).
    @Volatile private var gpsMarkerLat = Double.NaN
    @Volatile private var gpsMarkerLon = Double.NaN
    @Volatile private var gpsMarkerBearing = Double.NaN
    @Volatile private var gpsMarkerAccuracy = 0.0

    /**
     * The frame the display holds: the emitted bitmap's dimensions and the viewport
     * published with it, as one immutable snapshot. Written once per emission (one
     * volatile write, so the predicate never mixes dimensions of one frame with the
     * viewport of another) and read by [overrunWindowCovers].
     */
    @Volatile private var emittedFrame: EmittedFrame? = null

    /** Dimensions + viewport of the frame currently displayed by the UI. */
    internal data class EmittedFrame(
        val width: Int,
        val height: Int,
        val viewport: RenderViewport
    )

    // ---- Double buffers ----
    internal val bufferLock = ReentrantLock()
    internal var backBuffer: Bitmap? = null
    internal var frontBuffer: Bitmap? = null
    internal var frontBufferEpoch = -1L
    internal var frontBufferLat = 0.0
    internal var frontBufferLon = 0.0
    internal var frontBufferMag = 0.0
    /** The angle (radians) of the most recently rendered map. */
    val renderedAngle: Double get() = frontBufferAngle
    internal var frontBufferAngle = 0.0

    // ---- Last emitted frame (reused when the front buffer did not change) ----
    internal var frontBufferSeq = 0L
    private var lastEmittedSeq = -1L

    /** Magnification of the most recently completed native render (front buffer). */
    val lastRenderedMagnification: Double get() = frontBufferMag

    // ---- Tile cache ----
    internal val tileCache = TileCache()

    // ---- Epoch for stale render detection ----
    internal val epoch = AtomicLong(0)
    internal val logCounter = AtomicInteger(0)

    // ---- Frame emitted to UI (atomic: bitmap + producing viewport + marker snapshot) ----

    /** Viewport state used for the currently visible map image (matches JavaScout current*). */
    data class RenderViewport(
        val lat: Double,
        val lon: Double,
        val mag: Double,
        val angle: Double
    )

    /** Marker state carried by the most recently emitted front buffer frame. */
    data class MarkerSnapshot(
        val lat: Double,
        val lon: Double,
        val bearing: Double,
        val accuracy: Double
    ) {
        val visible: Boolean get() = !lat.isNaN() && !lon.isNaN()
    }

    /** One atomic emission per rendered frame — bitmap, the viewport that produced it,
     *  and the marker state that rode with it. The overlay consumes all three together,
     *  so it can never combine state from different frames. */
    data class FrameState(
        val bitmap: Bitmap?,
        val viewport: RenderViewport,
        val marker: MarkerSnapshot
    )

    private val _frameFlow = MutableStateFlow(
        FrameState(
            null,
            RenderViewport(currentLat, currentLon, currentMag, currentAngle),
            MarkerSnapshot(Double.NaN, Double.NaN, Double.NaN, 0.0)
        )
    )
    val frameFlow: StateFlow<FrameState> = _frameFlow.asStateFlow()

    private val _currentViewportFlow = MutableStateFlow(RenderViewport(currentLat, currentLon, currentMag, currentAngle))
    val currentViewportFlow: StateFlow<RenderViewport> = _currentViewportFlow.asStateFlow()

    /** Last RENDERED viewport position (updated after each render completes). */
    @Volatile var renderedLat = DEFAULT_LATITUDE
    @Volatile var renderedLon = DEFAULT_LONGITUDE
    @Volatile var renderedMag = DEFAULT_MAGNIFICATION

    // ---- Render job ----
    internal data class RenderJob(
        val lat: Double,
        val lon: Double,
        val mag: Double,
        val angle: Double,
        val forceFullRender: Boolean,
        val favoriteLats: DoubleArray?,
        val favoriteLons: DoubleArray?,
        val searchSelectedLat: Double,
        val searchSelectedLon: Double,
        val routeLats: DoubleArray?,
        val routeLons: DoubleArray?,
        val routeColour: Int,
        val routeStartLat: Double,
        val routeStartLon: Double,
        val routeDestLat: Double,
        val routeDestLon: Double,
        val gpsMarkerLat: Double,
        val gpsMarkerLon: Double,
        val gpsMarkerBearing: Double,
        val gpsMarkerAccuracy: Double,
        val width: Int,
        val height: Int,
        val jobEpoch: Long,
        val queuedMs: Long
    ) {
        val hasOverlays: Boolean
            get() = (favoriteLats != null && favoriteLats!!.isNotEmpty()) ||
                    !searchSelectedLat.isNaN() ||
                    (routeLats != null && routeLats!!.isNotEmpty())
    }

    // ---- Pending render (viewport + marker snapshot at submit time) ----
    @Volatile private var pendingRender: PendingRender? = null

    private data class PendingRender(
        val lat: Double, val lon: Double, val mag: Double, val angle: Double,
        val forceFullRender: Boolean,
        val markerLat: Double, val markerLon: Double,
        val markerBearing: Double, val markerAccuracy: Double
    )

    // ---- Channels (coroutine-safe, non-blocking) ----
    private val debounceSignal = Channel<Unit>(Channel.CONFLATED)
    private val renderQueue = Channel<RenderJob>(Channel.CONFLATED)

    // ---- Jobs ----
    private var debounceJob: Job? = null
    private var renderJob: Job? = null
    private var isShutdown = false

    // ---- View change listeners ----
    internal val listeners = mutableListOf<ViewChangeListener>()

    fun interface ViewChangeListener {
        fun onViewChanged(lat: Double, lon: Double, mag: Double, angle: Double)
    }

    fun addViewChangeListener(listener: ViewChangeListener) {
        listeners.add(listener)
    }

    fun removeViewChangeListener(listener: ViewChangeListener) {
        listeners.remove(listener)
    }

    // ---- Public API ----

    fun requestRenderPreserveRoute(lat: Double, lon: Double, mag: Double) {
        requestRenderPreserveRoute(lat, lon, mag, currentAngle)
    }

    fun requestRenderPreserveRoute(lat: Double, lon: Double, mag: Double, angle: Double) {
        val oldLat = currentLat; val oldLon = currentLon
        val oldMag = currentMag; val oldAngle = currentAngle
        currentLat = lat; currentLon = lon; currentMag = mag; currentAngle = angle
        emitCurrentViewport()
        submitDebounced(lat, lon, mag, angle, oldLat, oldLon, oldMag, oldAngle, forceFullRender = false)
    }

    fun requestRender(lat: Double, lon: Double, mag: Double) {
        requestRender(lat, lon, mag, currentAngle)
    }

    fun requestRender(lat: Double, lon: Double, mag: Double, angle: Double) {
        requestRender(lat, lon, mag, angle, forceFullRender = false)
    }

    fun requestRender(lat: Double, lon: Double, mag: Double, angle: Double, forceFullRender: Boolean) {
        val oldLat = currentLat; val oldLon = currentLon
        val oldMag = currentMag; val oldAngle = currentAngle
        currentLat = lat; currentLon = lon; currentMag = mag; currentAngle = angle
        emitCurrentViewport()
        if (DEBUG_RENDER_HOT_PATH) {
            Log.d(TAG, "requestRender mag=" + mag + " (was " + oldMag + ")")
        }
        submitDebounced(lat, lon, mag, angle, oldLat, oldLon, oldMag, oldAngle, forceFullRender)
    }

    /**
     * Render [mag] immediately, bypassing the pan/zoom debounce (spec: smooth-zoom -
     * Eased zoom animation on discrete zoom input; design D3).
     *
     * Used for one walked magnification step: a step is already paced by the LANDING
     * of the previous step's frame, so the debounce would only add latency
     * (`zoomDebounceMs` per step, ~16 steps for a four-level entry).
     *
     * A pending debounced request is RE-TARGETED to this magnification instead of
     * being dropped: a zoom request that fired later would render the PREVIOUS
     * magnification after this one and step the display backward (the walk compares
     * against the front buffer's magnification, so a backward frame stalls it). A
     * pending forced overlay render keeps its flag, so a route/favourites/search
     * update in flight is never lost (spec: map-render - Forced overlay renders are
     * never dropped).
     */
    fun requestRenderImmediate(lat: Double, lon: Double, mag: Double, angle: Double) {
        val oldMag = currentMag
        currentLat = lat; currentLon = lon; currentMag = mag; currentAngle = angle
        emitCurrentViewport()
        Log.d(
            TAG,
            "requestRenderImmediate mag=" + mag + " (was " + oldMag + ")"
        )
        val pending = pendingRender
        if (pending != null) {
            pendingRender = pending.copy(lat = lat, lon = lon, mag = mag, angle = angle)
        }
        enqueueRenderJob(
            lat, lon, mag, angle,
            forceFullRender = pending?.forceFullRender == true,
            markerLat = gpsMarkerLat,
            markerLon = gpsMarkerLon,
            markerBearing = gpsMarkerBearing,
            markerAccuracy = gpsMarkerAccuracy
        )
    }

    private fun emitCurrentViewport() {
        _currentViewportFlow.value = RenderViewport(currentLat, currentLon, currentMag, currentAngle)
    }

    fun setRoute(
        routeLats: DoubleArray?,
        routeLons: DoubleArray?,
        startLat: Double,
        startLon: Double,
        destLat: Double,
        destLon: Double
    ) {
        this.routeLats = routeLats
        this.routeLons = routeLons
        routeStartLat = startLat
        routeStartLon = startLon
        routeDestLat = destLat
        routeDestLon = destLon
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    fun clearRoute() {
        routeLats = null
        routeLons = null
        routeStartLat = Double.NaN
        routeStartLon = Double.NaN
        routeDestLat = Double.NaN
        routeDestLon = Double.NaN
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    /**
     * Set the colour the active route's fill is drawn in (ARGB; 0 keeps the stylesheet's colour).
     * A change re-renders the current view in one full frame — no stylesheet reload.
     */
    fun setRouteColour(colour: Int) {
        if (routeColour == colour) return
        routeColour = colour
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    fun setFavoriteLocations(favorites: Array<com.framstag.libosmscout.client.FavoriteLocation>) {
        if (favorites.isNotEmpty()) {
            val lats = DoubleArray(favorites.size)
            val lons = DoubleArray(favorites.size)
            for (i in favorites.indices) {
                lats[i] = favorites[i].lat
                lons[i] = favorites[i].lon
            }
            favoriteLats = lats
            favoriteLons = lons
        } else {
            favoriteLats = null
            favoriteLons = null
        }
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    fun setSearchSelected(lat: Double, lon: Double) {
        searchSelectedLat = lat
        searchSelectedLon = lon
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    fun clearSearchSelected() {
        searchSelectedLat = Double.NaN
        searchSelectedLon = Double.NaN
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    /**
     * Record the marker state for the next render job. Storage only — the marker
     * is drawn by the Compose overlay from the frame snapshot, never natively.
     */
    fun setGpsMarkerState(lat: Double, lon: Double, bearing: Double, accuracy: Double) {
        gpsMarkerLat = lat
        gpsMarkerLon = lon
        gpsMarkerBearing = bearing
        gpsMarkerAccuracy = accuracy
    }

    /** Clear the marker; the next emitted frame carries no marker. */
    fun clearGpsMarkerState() {
        gpsMarkerLat = Double.NaN
        gpsMarkerLon = Double.NaN
        gpsMarkerBearing = Double.NaN
        gpsMarkerAccuracy = 0.0
        bufferLock.withLock {
            emitFrame(
                RenderViewport(frontBufferLat, frontBufferLon, frontBufferMag, frontBufferAngle),
                MarkerSnapshot(Double.NaN, Double.NaN, Double.NaN, 0.0)
            )
        }
    }

    /**
     * Emit the current front buffer to the UI. The bitmap handed to Compose is
     * reused when the front buffer content is unchanged since the last emission
     * (same front-buffer sequence) AND the previously emitted bitmap has the same
     * dimensions as the buffer being emitted — unchanged frames allocate no new
     * bitmap. The emitted bitmap is always an independent copy (never shares
     * backing storage with the front buffer, which the next render overwrites).
     * The previous emitted bitmap is never recycled here: Compose may still be
     * drawing it; GC reclaims it once unreferenced.
     *
     * The "is this frame unchanged?" answer comes from that sequence alone: the bitmap the
     * frame flow already holds IS the previously emitted frame, so no separate held copy exists
     * for the comparison (spec: `render-performance` — The displayed frame is not duplicated for
     * reuse detection).
     */
    internal fun emitFrame(viewport: RenderViewport, marker: MarkerSnapshot) {
        val fb = frontBuffer ?: return
        val emitted = _frameFlow.value.bitmap
        val reuse = frontBufferSeq == lastEmittedSeq &&
            emitted != null &&
            emitted.width == fb.width &&
            emitted.height == fb.height
        val frame = if (reuse) emitted!! else fb.copy(Bitmap.Config.ARGB_8888, true)
        lastEmittedSeq = frontBufferSeq
        // One atomic snapshot of the frame the DISPLAY now holds (dimensions and the
        // viewport published with it). The coverage predicate reads this, never the
        // renderer's private front buffer: the display's offset and the renderer's
        // decision whether a render is needed must describe one frame, or the two can
        // disagree into a frozen pan (spec: canvas-overrun — Coverage and display never
        // disagree into a freeze).
        emittedFrame = EmittedFrame(
            width = frame.width,
            height = frame.height,
            viewport = viewport
        )
        _frameFlow.value = FrameState(frame, viewport, marker)
    }

    /**
     * Update the renderer's target viewport without submitting a render. Use this
     * in follow mode so the next render is centered on the new position, not the
     * previous frame's center.
     */
    fun prepareViewport(lat: Double, lon: Double, mag: Double, angle: Double) {
        currentLat = lat
        currentLon = lon
        currentMag = mag
        currentAngle = normalizeAngle(angle)
        emitCurrentViewport()
        Log.d(TAG, "prepareViewport mag=$mag angle=${Math.toDegrees(currentAngle)}")
    }

    /**
     * Invalidate all cached tiles and force a full re-render.
     * Used after a style sheet change (e.g. daylight flag) so no tiles or
     * front-buffer content from the previous style variant survive.
     */
    fun invalidateStyle() {
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    /**
     * Invalidate all cached tiles and force a full re-render after map data
     * changed (e.g. the basemap was downloaded, updated, or deleted while the
     * app runs). Same mechanics as [invalidateStyle]: cached tiles were
     * rendered without the new data and must not survive.
     */
    fun invalidateData() {
        epoch.incrementAndGet()
        tileCache.clear()
        submitDebounced(currentLat, currentLon, currentMag, currentAngle,
            currentLat, currentLon, currentMag, currentAngle, forceFullRender = true)
    }

    fun shutdown() {
        isShutdown = true
        debounceJob?.cancel()
        renderJob?.cancel()
        debounceSignal.close()
        renderQueue.close()
        bufferLock.withLock {
            backBuffer?.recycle(); frontBuffer?.recycle()
            backBuffer = null; frontBuffer = null
        }
        // The displayed-frame snapshot goes with the buffers: no frame means no window
        // to serve, so the predicate reports "not covered" and the next request renders.
        emittedFrame = null
        tileCache.clear()
    }

    /**
     * Storage a suspension gave up ([releaseRenderStorage]), for the diagnostics record and
     * for tests.
     */
    data class ReleasedRenderStorage(
        val tilesCleared: Int,
        val frameBuffersReleased: Int,
        val idleTargetsReleased: Int
    )

    /**
     * Releases the frame and tile storage this renderer holds for the phone surface, without
     * shutting it down: the next render request renders from scratch (spec:
     * `map-canvas-screen` — Phone-owned storage is released, the shared cache is not). The
     * shared native tile-data cache is deliberately untouched — the car surface renders from
     * it while the phone is suspended.
     *
     * The order below is the race argument, and every step is needed:
     *
     *  1. the render epoch is bumped first, so a render already in flight discards its result
     *     instead of swapping a buffer in behind the release — every commit path checks the
     *     epoch under [bufferLock];
     *  2. a queued-but-unstarted render is dropped (`pendingRender`), so the debounce loop
     *     cannot start a fresh render into the storage just released. The two lifetime loops
     *     (`debounceJob`, `renderJob`) are NOT cancelled: they consume the renderer's channels
     *     for as long as the renderer lives, and cancelling them would leave a renderer that
     *     can never render again — the resume render included;
     *  3. the two frame buffers are recycled under [bufferLock]. They are renderer-private —
     *     no other component ever holds them — so recycling is safe, exactly as in
     *     [shutdown];
     *  4. the tile cache is cleared. Its bitmaps are only *dropped*, never recycled: a tile
     *     may still be referenced by a render in flight, the rule [TileCache.clear] follows;
     *  5. the last emitted frame is dropped the same way and never recycled — Compose may
     *     still be drawing it ([emitFrame]'s documented rule), so the GC reclaims it. Dropping
     *     it and resetting [lastEmittedSeq] also guarantees the next frame is a fresh copy
     *     rather than a reused stale one;
     *  6. the pool's idle targets are released: nobody draws with a target the pool holds
     *     free, so this cannot alias a live target.
     *
     * No native render call happens here — only reference drops and two short locks — so this
     * is safe from a lifecycle or presence callback. The renderer stays usable: [isShutdown]
     * is untouched and the channels stay open.
     */
    fun releaseRenderStorage(): ReleasedRenderStorage {
        epoch.incrementAndGet()
        pendingRender = null

        var buffers = 0
        bufferLock.withLock {
            backBuffer?.let { it.recycle(); buffers++ }
            backBuffer = null
            frontBuffer?.let { it.recycle(); buffers++ }
            frontBuffer = null
            // A released frame must never match a later emission: bump the sequence and
            // forget what was emitted.
            frontBufferSeq++
            frontBufferEpoch = -1L
            lastEmittedSeq = -1L
            // No frame means no window to serve, so the next request renders (same rule as
            // [shutdown]).
            emittedFrame = null
        }

        val tiles = tileCache.size()
        tileCache.clear()
        // The frame flow must not keep the released frame alive: a StateFlow retains its last
        // value, and that value would be the only remaining reference to the emitted bitmap
        // once the UI state dropped it. Publishing a bitmap-less frame frees it and tells every
        // collector "no frame" (the ViewModel's collector ignores a null bitmap).
        _frameFlow.value = FrameState(
            bitmap = null,
            viewport = RenderViewport(renderedLat, renderedLon, renderedMag, renderedAngle),
            marker = MarkerSnapshot(Double.NaN, Double.NaN, Double.NaN, 0.0)
        )
        return ReleasedRenderStorage(
            tilesCleared = tiles,
            frameBuffersReleased = buffers,
            idleTargetsReleased = RenderBitmapPool.releaseIdle()
        )
    }

    /** Tile cache size (test-only observable; production never reads it). */
    @VisibleForTesting
    internal fun tileCacheSize(): Int = tileCache.size()

    // ---- Internal: Debounce ----

    private fun submitDebounced(
        lat: Double, lon: Double, mag: Double, angle: Double,
        oldLat: Double, oldLon: Double, oldMag: Double, oldAngle: Double,
        forceFullRender: Boolean
    ) {
        val isZoom = mag != oldMag || angle != oldAngle || forceFullRender

        if (DEBUG_RENDER_HOT_PATH) {
            Log.d(TAG, "submitDebounced mag=" + mag + " (old " + oldMag + ") zoom=" + isZoom + " force=" + forceFullRender + " frontMag=" + frontBufferMag)
        }

        // A window shift inside the overrun frame is served by the DISPLAY (the
        // frame is drawn at its display offset, see spec canvas-overrun — a pan
        // inside the margin moves the window without native work). The renderer
        // only decides whether a render is still needed: covered → no job.
        var windowCovered = false
        if (frontBuffer != null) {
            windowCovered = overrunWindowCovers(lat, lon, mag, angle)
        }
        if (!isZoom && windowCovered) {
            // No render is needed, but a pending forced render
            // (forceFullRender=true: route set/clear, favorites, search selection,
            // stylesheet switch, epoch bump) changed overlays, not tiles — discarding
            // it would leave the new overlay undrawn until some gesture triggers a
            // full render (stale route after reroute). Keep forced renders so they
            // execute after the debounce even when the camera never moved.
            if (pendingRender?.forceFullRender != true) {
                pendingRender = null
            }
            return
        }

        pendingRender = PendingRender(lat, lon, mag, angle, forceFullRender,
            gpsMarkerLat, gpsMarkerLon, gpsMarkerBearing, gpsMarkerAccuracy)
        debounceSignal.trySend(Unit)

        if (debounceJob == null || debounceJob!!.isCompleted) {
            startDebounceLoop()
        }
    }

    private fun startDebounceLoop() {
        debounceJob = scope.launch {
            while (!isShutdown) {
                // Wait for signal
                debounceSignal.receive()
                if (isShutdown) break

                // Determine debounce duration from current pending render type.
                // Compare against the FRONT BUFFER mag (currentMag is already
                // updated to the requested mag by requestRender, so comparing
                // against it would always report "not a zoom").
                val req = pendingRender ?: continue
                val isZoom = req.mag != frontBufferMag
                val isRotate = req.angle != frontBufferAngle
                val timeout = when {
                    isZoom -> zoomDebounceMs
                    isRotate -> rotateDebounceMs
                    else -> panDebounceMs
                }

                delay(timeout)
                if (isShutdown) break

                val finalReq = pendingRender ?: continue
                pendingRender = null
                Log.d(TAG, "debounce enqueue mag=" + finalReq.mag + " (zoom=" + isZoom + ", timeout=" + timeout + ")")
                enqueueRenderJob(finalReq.lat, finalReq.lon, finalReq.mag, finalReq.angle, finalReq.forceFullRender,
                    finalReq.markerLat, finalReq.markerLon, finalReq.markerBearing, finalReq.markerAccuracy)
            }
        }
    }

    // ---- Internal: Render job queue ----

    private fun enqueueRenderJob(
        lat: Double, lon: Double, mag: Double, angle: Double, forceFullRender: Boolean,
        markerLat: Double, markerLon: Double, markerBearing: Double, markerAccuracy: Double
    ) {
        if (screenWidth <= 0 || screenHeight <= 0) {
            Log.w(TAG, "enqueueRenderJob skipped: screen " + screenWidth + "x" + screenHeight)
            return
        }
        // Render at overrun size for sub-region blit during pan.
        // extractCenterRegion() extracts the visible screen-sized portion.
        val renderW = (screenWidth * canvasOverrun).toInt()
        val renderH = (screenHeight * canvasOverrun).toInt()
        val jobEpoch = epoch.get()

        val job = RenderJob(lat, lon, mag, angle, forceFullRender,
            favoriteLats, favoriteLons,
            searchSelectedLat, searchSelectedLon,
            routeLats, routeLons,
            routeColour,
            routeStartLat, routeStartLon,
            routeDestLat, routeDestLon,
            markerLat, markerLon, markerBearing, markerAccuracy,
            renderW, renderH, jobEpoch, System.currentTimeMillis())

        renderQueue.trySend(job)

        if (renderJob == null || renderJob!!.isCompleted) {
            startRenderLoop()
        }
    }

    private fun startRenderLoop() {
        renderJob = scope.launch {
            for (job in renderQueue) {
                if (isShutdown) break
                executeRender(job)
            }
        }
    }

    // ---- Internal: Geographic tile cache ----

    /** Pixel size of one geographic tile in the render buffer (256px @ 96dpi scaled by dpi). */
    internal val tileSizePx: Int
        get() = (256.0 * dpi / ProjectionUtils.REFERENCE_DPI).roundToInt()

    /** Inverse Mercator: yFrac in [0,1] from the top of the world → latitude in degrees. */
    internal fun mercatorInv(yFrac: Double): Double =
        Math.toDegrees(atan(sinh(Math.PI * (1.0 - 2.0 * yFrac))))

    internal fun tileX(lon: Double, n: Long): Long {
        val x = ((lon + 180.0) / 360.0 * n).toLong()
        return x.coerceIn(0, n - 1)
    }

    internal fun tileY(lat: Double, n: Long): Long {
        val latRad = Math.toRadians(lat)
        val y = ((1.0 - ln(tan(latRad) + 1.0 / cos(latRad)) / Math.PI) / 2.0 * n).toLong()
        return y.coerceIn(0, n - 1)
    }

    internal fun tileTopLeft(x: Long, y: Long, n: Long): Pair<Double, Double> {
        val lon = x / n.toDouble() * 360.0 - 180.0
        val lat = mercatorInv(y / n.toDouble())
        return Pair(lat, lon)
    }


    // ---- Internal: Overrun window (pan/follow display) ----

    /**
     * Whether the requested window is still served by the overrun frame in hand:
     * the requested center's rotated screen delta from the frame's own viewport
     * center stays inside the overrun margin (minus [BLIT_COVER_SLACK_PX]).
     *
     * Pure predicate — the display applies the offset itself (spec canvas-overrun:
     * Overrun window shift for pan); the renderer only decides whether a native
     * render is still needed. No pixels are copied and no frame is emitted here:
     * a covered request leaves the displayed frame exactly as it is.
     *
     * The margin/slack contract is shared with the display through
     * [OverrunWindow.shiftPx] (canvas inflated by the slack), so the
     * coverage test and the applied clamp can never disagree — the display's clamp
     * is the same computation with the real canvas size.
     *
     * Takes the frame snapshot under [bufferLock] (bitmap + the viewport its pixels
     * were rendered with must match). The lock is never held across a native render —
     * only across the short buffer swap/copy — and the UI path calls this at most
     * once per render request, not per touch event.
     */
    internal fun overrunWindowCovers(
        newLat: Double, newLon: Double, newMag: Double, newAngle: Double
    ): Boolean {
        val sw = screenWidth; val sh = screenHeight
        if (sw <= 0 || sh <= 0) return false
        // The frame the DISPLAY holds — the one actually emitted — not this renderer's
        // own front buffer: sharing the math while reading different frames is what left
        // the pan frozen on device (the renderer said "covered" for a frame the display
        // could not shift). A frame the display cannot serve is NOT covered, so the
        // request survives and the pan gets a re-centered frame
        // (spec: canvas-overrun — Coverage and display never disagree into a freeze).
        val frame = emittedFrame ?: return false
        if (frame.width <= 0 || frame.height <= 0) return false
        // A zoom or an angle change is never served by the overrun frame: the frame in
        // hand has the wrong magnification/rotation (spec: map-render).
        if (newMag != frame.viewport.mag) return false
        if (newAngle != frame.viewport.angle) return false

        // The window must stay inside the overrun margin MINUS the slack reserve (a
        // request at the very edge would otherwise be "covered" and the map would stick
        // there). A frame whose margin is not wider than the reserve cannot serve any
        // shift at all, and has no margin to clamp into.
        val marginX = (frame.width - sw) / 2.0
        val marginY = (frame.height - sh) / 2.0
        if (marginX <= BLIT_COVER_SLACK_PX || marginY <= BLIT_COVER_SLACK_PX) return false

        val offset = OverrunWindow.shiftPx(
            newLat, newLon,
            frame.viewport.lat, frame.viewport.lon,
            frame.viewport.mag, frame.viewport.angle,
            frame.width, frame.height,
            sw + (2 * BLIT_COVER_SLACK_PX).toInt(),
            sh + (2 * BLIT_COVER_SLACK_PX).toInt(),
            dpi
        )
        return !offset.clamped
    }

    private fun normalizeAngle(rad: Double): Double {
        var r = rad
        while (r <= -Math.PI) r += 2.0 * Math.PI
        while (r > Math.PI) r -= 2.0 * Math.PI
        return r
    }

    companion object {
        internal const val TAG = "MapRenderer"

        /**
         * Renderer diagnostics on the per-request hot path (a gesture can issue
         * hundreds of requests per second). Off in normal runs — flip locally when
         * debugging the request/debounce path, never in a release build
         * (spec render-performance — Pan hot path stays off the frame budget).
         */
        internal const val DEBUG_RENDER_HOT_PATH = false

        const val DEFAULT_MAGNIFICATION = 5.0
        const val DEFAULT_LATITUDE = 51.5142273
        const val DEFAULT_LONGITUDE = 7.4652789
        const val DEFAULT_CANVAS_OVERRUN = 1.2

        /**
         * Margin (px) reserved around the visible window in the blit covered-check
         * for the follow-mode display loop's prediction offset. Without it a render
         * request at the overrun edge would be "covered" and the map would stick at
         * the edge instead of re-rendering.
         */
        const val BLIT_COVER_SLACK_PX = 32.0
    }
}
