package com.naviveylin.mapcanvas

import com.naviveylin.mapcanvas.MapRenderer.MarkerSnapshot
import com.naviveylin.mapcanvas.MapRenderer.RenderJob
import com.naviveylin.mapcanvas.MapRenderer.RenderViewport
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.RectF
import android.util.Log
import com.naviveylin.core.geometry.ProjectedViewport
import com.naviveylin.core.geometry.ProjectionUtils
import com.naviveylin.core.platform.MapRenderUtil
import com.naviveylin.core.platform.RenderBitmapPool
import com.naviveylin.settings.RenderMode
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.ensureActive
import kotlin.coroutines.coroutineContext
import kotlin.math.floor
import kotlin.math.pow
import kotlin.concurrent.withLock
import kotlin.math.tan
import com.naviveylin.mapstate.normalizeAngle

/**
 * Compose the viewport from cached geographic tiles into [result], rendering only
 * missing tiles via the native renderer. Returns false when the tile path cannot
 * serve the viewport (antimeridian, tile render failure) — the caller then releases
 * the target and falls back to a full render.
 *
 * [result] is a pooled render target (spec: `render-performance` — Reusable render
 * target for map frames); this function never releases or recycles it.
 */
internal suspend fun MapRenderer.renderFromTiles(job: RenderJob, result: Bitmap): Boolean {
    // Render at the overrun size (job.width/height) so the emitted frame has
    // margin around the visible region — the follow-mode display loop offsets
    // within that margin to scroll smoothly between GPS fixes.
    val W = result.width; val H = result.height
    if (W <= 0 || H <= 0) return false
    val vp = ProjectionUtils.viewport(job.lat, job.lon, job.mag, W, H, dpi, job.angle)
    val rotated = job.angle != 0.0
    // Visible geo bounds. With rotation the top-left/bottom-right diagonal
    // alone misses the other two corners, so use all four screen corners.
    val corners = viewportCorners(vp, W, H, rotated)
    val minLat = corners.minOf { it.first }
    val maxLat = corners.maxOf { it.first }
    val minLon = corners.minOf { it.second }
    val maxLon = corners.maxOf { it.second }
    if (maxLon - minLon > 180.0) return false // antimeridian — fall back to full render
    val n = 1L shl floor(job.mag).toInt()
    val xMin = tileX(minLon, n); val xMax = tileX(maxLon, n)
    val yMin = tileY(maxLat, n); val yMax = tileY(minLat, n)
    if (xMax - xMin > 4 || yMax - yMin > 4) return false // sanity guard

    val canvas = Canvas(result)
    val curEpoch = epoch.get()
    val rotationDegrees = Math.toDegrees(job.angle).toFloat()
    var renderedAny = false
    for (y in yMin..yMax) {
        for (x in xMin..xMax) {
            // Abort between tiles when the renderer was shut down (e.g. a
            // re-entry created a new renderer): the blocking JNI render of the
            // current tile still finishes, but the old loop must not keep
            // rendering stale tiles and stall the new renderer (JNI mutex).
            coroutineContext.ensureActive()
            val tile = cachedOrRenderedTile(job, x, y, curEpoch) ?: return false
            drawTile(canvas, vp, tile, job, x, y, n, rotated, rotationDegrees, W, H)
            renderedAny = true
        }
    }
    return renderedAny
}

/**
 * The tile at ([x], [y]) for [job] at [curEpoch]: from the cache, or rendered and cached. Null means the pixel
 * render was refused, which is the signal the whole frame falls back to the native path.
 */
private fun MapRenderer.cachedOrRenderedTile(
    job: RenderJob,
    x: Long,
    y: Long,
    curEpoch: Long,
): Bitmap? {
    val key = TileCache.TileKey(floor(job.mag).toInt(), x.toInt(), y.toInt(), dpi)
    val cached = tileCache.getLogged(key, curEpoch)
    if (cached != null) return cached
    val t0 = System.currentTimeMillis()
    val pixels = renderTilePixels(x.toInt(), y.toInt(), floor(job.mag).toInt(), job)
    if (pixels == null) return null
    val renderMs = System.currentTimeMillis() - t0
    val tile = Bitmap.createBitmap(pixels, tileSizePx, tileSizePx, Bitmap.Config.ARGB_8888)
    tileCache.put(key, tile, curEpoch)
    Log.d(MapRenderer.TAG, "tile rendered z=" + job.mag + " x=" + x + " y=" + y +
            " (" + renderMs + "ms, " + tileSizePx + "x" + tileSizePx + ")")
    return tile
}

/**
 * Draws one tile at its north-up place. A rotated frame rotates the whole canvas about the VIEWPORT CENTER:
 * rotating each tile around its own corner instead shifts content by up to ~d*θ for tiles far from the center,
 * which breaks overlay alignment — the Compose marker overlay projects about the center, so the map and the
 * marker would disagree by that same error.
 */
private fun MapRenderer.drawTile(
    canvas: Canvas,
    vp: ProjectedViewport,
    tile: Bitmap,
    job: RenderJob,
    x: Long,
    y: Long,
    n: Long,
    rotated: Boolean,
    rotationDegrees: Float,
    width: Int,
    height: Int,
) {
    val (tLat, tLon) = tileTopLeft(x, y, n)
    // continuous-pinch-zoom: tile bitmaps are rendered at their floor
    // integer level; at a fractional magnification the on-screen tile
    // size is 2^(z − floor(z))× the natural tile size. Drawing the
    // tile at its natural size leaves seams and shows shrunken tile
    // content ("smaller map rectangles").
    val tileDisplayPx = tileSizePx * Math.pow(
        2.0, job.mag - floor(job.mag)
    ).toFloat()
    if (rotated) {
        canvas.save()
        canvas.rotate(rotationDegrees, width / 2f, height / 2f)
    }
    val (px, py) = vp.geoToScreen(tLat, tLon)
    val dst = RectF(
        px.toFloat(), py.toFloat(),
        px.toFloat() + tileDisplayPx, py.toFloat() + tileDisplayPx
    )
    canvas.drawBitmap(tile, null, dst, null)
    if (rotated) canvas.restore()
    Log.d(MapRenderer.TAG, "tile copied z=" + job.mag + " x=" + x + " y=" + y +
            " at (" + px.toInt() + "," + py.toInt() + ") size=" + tileDisplayPx.toInt() +
            (if (rotated) " rot=" + rotationDegrees.toInt() else ""))
}

/**
 * The viewport's visible geographic corners, as (lat, lon) pairs: all four when the view is rotated (the
 * top-left/bottom-right diagonal alone misses the other two), and the diagonal otherwise.
 */
private fun viewportCorners(
    vp: ProjectedViewport,
    width: Int,
    height: Int,
    rotated: Boolean
): List<Pair<Double, Double>> =
    if (rotated) {
        listOf(
            vp.screenToGeoRotated(0.0, 0.0),
            vp.screenToGeoRotated(width.toDouble(), 0.0),
            vp.screenToGeoRotated(0.0, height.toDouble()),
            vp.screenToGeoRotated(width.toDouble(), height.toDouble())
        )
    } else {
        listOf(
            vp.screenToGeo(0.0, 0.0),
            vp.screenToGeo(width.toDouble(), height.toDouble())
        )
    }

/**
 * Render one geographic tile via the native renderer. A tile is just a
 * viewport centered on the tile at the tile's magnification level, sized
 * so the projection covers exactly one tile (256px @ 96dpi scaled by dpi).
 */
internal fun MapRenderer.renderTilePixels(x: Int, y: Int, level: Int, job: RenderJob): IntArray? {
    val n = 1L shl level
    val lonMin = x / n.toDouble() * 360.0 - 180.0
    val lonMax = (x + 1) / n.toDouble() * 360.0 - 180.0
    // mercatorInv already applies the (1 - 2*yFrac) inversion — pass the raw
    // tile yFrac (y/n), NOT (1 - 2*y/n), or the yFrac gets double-inverted and
    // the tile is rendered ~0.5° too far south (wrong map content).
    val latMax = mercatorInv(y / n.toDouble())
    val latMin = mercatorInv((y + 1) / n.toDouble())
    val centerLat = (latMin + latMax) / 2.0
    val centerLon = (lonMin + lonMax) / 2.0
    return client.renderWithRouteAndPois(
        tileSizePx, tileSizePx, centerLat, centerLon, 0.0, 2.0.pow(level),
        dpi,
        job.routeLats, job.routeLons,
        job.favoriteLats, job.favoriteLons,
        job.searchSelectedLat, job.searchSelectedLon,
        null, null,
        job.routeColour
    )
}

// ---- Internal: Execute render ----

internal suspend fun MapRenderer.executeRender(job: RenderJob) {
    val startMs = System.currentTimeMillis()
    Log.d(MapRenderer.TAG, "executeRender start mag=" + job.mag + " epoch=" + job.jobEpoch + " curEpoch=" + epoch.get() +
            " " + job.width + "x" + job.height)

    // Tile path serves north-up views and serves as a fast live preview
    // during the rotation gesture. A forced full render (gesture end) uses
    // the native path so labels are drawn in the correct direction.
    // In DIRECT mode every render is a full native render — no tile cache.
    val tilePath = renderMode == RenderMode.TILES && (job.angle == 0.0 || !job.forceFullRender)
    var bitmap: Bitmap? = null
    if (tilePath && job.width > 0 && job.height > 0) {
        bitmap = acquireTileFrame(job)
    }
    if (bitmap == null) {
        bitmap = renderNativeFrame(job) ?: return
    }
    if (job.jobEpoch != epoch.get()) {
        Log.d(MapRenderer.TAG, "executeRender: stale epoch " + job.jobEpoch + " != " + epoch.get() + " — discarding mag=" + job.mag)
        RenderBitmapPool.release(bitmap)
        return
    }

    val elapsed = System.currentTimeMillis() - startMs
    val queueWait = startMs - job.queuedMs
    if (elapsed > slowRenderThresholdMs) {
        Log.w(MapRenderer.TAG, "Slow render: ${elapsed}ms (queue ${queueWait}ms) at mag=${job.mag} (${job.width}x${job.height})")
    } else if (logCounter.incrementAndGet() % 20 == 0) {
        Log.d(MapRenderer.TAG, "render complete ${elapsed}ms (queue ${queueWait}ms) mag=${job.mag} " +
                "angle=${Math.toDegrees(job.angle)}")
    }

    if (tilePath) {
        commitTileFrame(job, bitmap, elapsed)
    } else {
        commitFullFrame(job, bitmap, elapsed)
    }

    for (l in listeners) l.onViewChanged(job.lat, job.lon, job.mag, job.angle)
}

/**
 * Compose the frame from cached tiles, or answer null when the tile path cannot serve this viewport.
 *
 * The tile composition target comes from the pool (spec: render-performance — Reusable render target for map
 * frames) and is released again when the tile path cannot serve this viewport.
 */
private suspend fun MapRenderer.acquireTileFrame(job: RenderJob): Bitmap? {
    val tileTarget = RenderBitmapPool.acquire(job.width, job.height)
    val served = try {
        renderFromTiles(job, tileTarget)
    } catch (t: Throwable) {
        RenderBitmapPool.release(tileTarget)
        throw t
    }
    if (!served) {
        RenderBitmapPool.release(tileTarget)
        return null
    }
    Log.d(MapRenderer.TAG, "executeRender: tile path served mag=" + job.mag)
    return tileTarget
}

/**
 * One full native render, retried once: a JNI failure is the one failure worth a second attempt.
 *
 * @return the rendered frame, or null when the native render failed (it is logged)
 */
private suspend fun MapRenderer.renderNativeFrame(job: RenderJob): Bitmap? {
    for (attempt in 0 until 2) {
        val target = RenderBitmapPool.acquire(job.width, job.height)
        val rendered = try {
            MapRenderUtil.renderInto(
                client = client,
                target = target,
                lat = job.lat,
                lon = job.lon,
                angle = job.angle,
                magnification = 2.0.pow(job.mag),
                dpi = dpi,
                routeLats = job.routeLats,
                routeLons = job.routeLons,
                favoriteLats = job.favoriteLats,
                favoriteLons = job.favoriteLons,
                searchSelLat = job.searchSelectedLat,
                searchSelLon = job.searchSelectedLon,
                routeColour = job.routeColour
            )
        } catch (e: Exception) {
            RenderBitmapPool.release(target)
            if (attempt == 0) {
                Log.w(MapRenderer.TAG, "JNI render failed (retrying): ${e.message}")
                delay(100)
                continue
            }
            Log.e(MapRenderer.TAG, "JNI render failed: ${e.message}")
            return null
        } catch (t: Throwable) {
            // Includes cancellation: never strand a pooled target.
            RenderBitmapPool.release(target)
            throw t
        }
        if (rendered == null) {
            RenderBitmapPool.release(target)
            return null
        }
        return rendered
    }
    Log.e(MapRenderer.TAG, "executeRender: JNI render returned null at mag=" + job.mag + " — front buffer NOT updated")
    return null
}

/**
 * Commit a tile-path frame: the emitted front buffer is a copy, so it does not share backing storage with the
 * composition result that may be recycled later.
 */
private suspend fun MapRenderer.commitTileFrame(job: RenderJob, bitmap: Bitmap, elapsed: Long) {
    bufferLock.withLock {
        if (job.jobEpoch != epoch.get()) return@withLock
        frontBuffer?.recycle()
        frontBuffer = bitmap.copy(Bitmap.Config.ARGB_8888, true)
        frontBufferSeq++
        frontBufferEpoch = job.jobEpoch
        frontBufferLat = job.lat; frontBufferLon = job.lon
        frontBufferMag = job.mag; frontBufferAngle = normalizeAngle(job.angle)
        renderedLat = job.lat; renderedLon = job.lon; renderedMag = job.mag
        emitFrame(
            RenderViewport(frontBufferLat, frontBufferLon, frontBufferMag, frontBufferAngle),
            MarkerSnapshot(job.gpsMarkerLat, job.gpsMarkerLon, job.gpsMarkerBearing, job.gpsMarkerAccuracy)
        )
    }
    // The composition target is returned to the pool whether or not this frame
    // was committed (spec: render-performance — Reusable render target).
    RenderBitmapPool.release(bitmap)
    Log.d(MapRenderer.TAG, "executeRender: front buffer emitted (tiles) mag=" + job.mag + " (" + elapsed + "ms)")
}

/**
 * Commit a full render: swap it into the double buffer, then emit the finished frame whenever the epoch and
 * magnification still match.
 */
private suspend fun MapRenderer.commitFullFrame(job: RenderJob, bitmap: Bitmap, elapsed: Long) {
    val completionEpoch = epoch.get()
    // Rotated/full render path: swap into the double buffer, then extract
    // the screen-sized center region for display. Emit the finished frame
    // whenever epoch and magnification still match; angle drift during a
    // slow render is expected and the next job catches up.
    bufferLock.withLock {
        if (job.jobEpoch != epoch.get()) return@withLock

        if (backBuffer == null || backBuffer!!.width != job.width || backBuffer!!.height != job.height) {
            backBuffer?.recycle()
            backBuffer = Bitmap.createBitmap(job.width, job.height, Bitmap.Config.ARGB_8888)
        }
        // Blit rendered bitmap into backBuffer (GPU-accelerated copy, no
        // full-buffer IntArray round-trip). drawBitmap copies pixels into
        // backBuffer's own storage, so the pooled target can be released afterwards.
        Canvas(backBuffer!!).drawBitmap(bitmap, 0f, 0f, null)

        val tmp = frontBuffer
        frontBuffer = backBuffer
        backBuffer = tmp
        frontBufferSeq++
        frontBufferEpoch = job.jobEpoch
        frontBufferLat = job.lat; frontBufferLon = job.lon
        frontBufferMag = job.mag; frontBufferAngle = normalizeAngle(job.angle)
        renderedLat = job.lat; renderedLon = job.lon; renderedMag = job.mag
    }
    // Released whether the frame was committed or the epoch went stale: the pixels
    // live in backBuffer/the emitted copy from here on (spec: render-performance —
    // Reusable render target for map frames).
    RenderBitmapPool.release(bitmap)

    if (completionEpoch == epoch.get() && job.mag == frontBufferMag) {
        bufferLock.withLock {
            emitFrame(
                RenderViewport(frontBufferLat, frontBufferLon, frontBufferMag, frontBufferAngle),
                MarkerSnapshot(job.gpsMarkerLat, job.gpsMarkerLon, job.gpsMarkerBearing, job.gpsMarkerAccuracy)
            )
        }
        Log.d(MapRenderer.TAG, "executeRender: front buffer emitted mag=" + job.mag + " (" + elapsed + "ms)")
        return
    }
    Log.d(MapRenderer.TAG, "executeRender: front buffer NOT emitted — completionEpoch=" + completionEpoch + " cur=" + epoch.get() +
            " frontMag=" + frontBufferMag + " jobMag=" + job.mag + " jobAngle=" + job.angle)
}
