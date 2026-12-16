package com.naviveylin.auto.host

import com.naviveylin.auto.map.MapScreen
import java.util.Collections

/**
 * The car screens the running case built, so the rule that owns `Dispatchers.setMain` can stop them before it
 * restores Main ([MainDispatcherRule.finished]).
 *
 * The same shape as the app module's `EngineUnderTestRegistry`, for the same reason: a test builds a fresh screen
 * per case, the screen's scope is process-lifetime for the host it was built for, and the `cancel()` in its
 * `onDestroy` returns at once — so the resume of a `withContext(backgroundDispatcher)` hop can still dispatch onto
 * `Dispatchers.Main` while the next case installs its dispatcher. That is the
 * `Dispatchers.Main is used concurrently with setting it` of `TODO.md` §148 case 4, observed in CI run 48935302570
 * on `MapScreenTest`'s two host-thread cases (spec `unit-test-suite-runtime` — A finished case's screen is joined
 * before Main is restored).
 *
 * A screen is tracked with [track]. A class that constructs a screen without it keeps today's behaviour — the
 * screen is stopped by the next tracking class's teardown at the latest — which is the pre-existing behaviour
 * improved, not a new requirement.
 */
internal object ScreenUnderTestRegistry {

    private val screens = Collections.synchronizedList(mutableListOf<MapScreen>())

    /**
     * How many screens the last [shutdownAll] could not stop within the seam's bound. The rule's own report,
     * asserted by the guard pair: a teardown that cancels without waiting leaves this above zero, which is what
     * the delta's scenario "the teardown waits for a cancel that returns immediately" means in practice.
     */
    @Volatile
    private var unfinishedByTest = 0

    /** Track a screen this case built, so the rule's teardown joins it before Main is restored. */
    fun track(screen: MapScreen): MapScreen {
        screens.add(screen)
        return screen
    }

    /**
     * Cancel every tracked screen, run [drainScheduler] (the case's scheduler completes the work the screens
     * queued on it), then await each scope's completion (bounded — see [MapScreen.shutdownForTest]), recording
     * how many did not stop in time.
     */
    fun shutdownAll(drainScheduler: () -> Unit) {
        val finished = synchronized(screens) {
            val copy = screens.toList()
            screens.clear()
            copy
        }
        if (finished.isEmpty()) {
            unfinishedByTest = 0
            return
        }
        unfinishedByTest = finished.count { !it.shutdownForTest(drainScheduler) }
    }

    /** Screens of the last finished case whose scope was still alive when its teardown's bound expired. */
    fun screensThatOutlivedTheirTeardownForTest(): Int = unfinishedByTest
}
