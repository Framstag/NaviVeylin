package com.naviveylin.test

import com.naviveylin.platform.map.MapCanvasViewModel
import com.naviveylin.platform.map.shutdownForTest
import java.util.Collections

/**
 * The ViewModels the running case built, so the rule that owns `Dispatchers.setMain` can join them before it
 * restores Main ([MainDispatcherRule.finished]).
 *
 * The same shape as [EngineUnderTestRegistry], for the same reason: a case builds a [MapCanvasViewModel] whose
 * `viewModelScope` dispatches on `Dispatchers.Main`, and a `cancel()` that returns immediately leaves the resume
 * of a `Dispatchers.Default` coroutine dispatching onto `Dispatchers.Main` while the next case installs its
 * dispatcher — the `Dispatchers.Main is used concurrently with setting it` of item #1443 (spec
 * `unit-test-suite-runtime` — A finished case's ViewModel is joined before Main is restored).
 *
 * A ViewModel is registered through [MapCanvasViewModel.onCreatedForTest] while a rule is active; in production
 * the hook is null and no instance is retained.
 */
internal object ViewModelUnderTestRegistry {

    private val viewModels = Collections.synchronizedList(mutableListOf<MapCanvasViewModel>())

    /**
     * How many ViewModels the last [shutdownAll] could not stop within the seam's bound. The rule's own report,
     * asserted by the guard pair: a teardown that cancels without waiting leaves this above zero, which is what
     * the delta's scenario "the teardown waits for a cancel that returns immediately" means in practice.
     */
    @Volatile
    private var unfinishedByTest = 0

    /** Track a ViewModel this case built, so the rule's teardown joins it before Main is restored. */
    fun track(viewModel: MapCanvasViewModel): MapCanvasViewModel {
        viewModels.add(viewModel)
        return viewModel
    }

    /**
     * Cancel every tracked ViewModel, run [drainScheduler] (the case's scheduler completes the work the
     * ViewModels queued on it), then await each scope's completion (bounded — see
     * [MapCanvasViewModel.shutdownForTest]), recording how many did not stop in time.
     */
    fun shutdownAll(drainScheduler: () -> Unit) {
        val finished = synchronized(viewModels) {
            val copy = viewModels.toList()
            viewModels.clear()
            copy
        }
        if (finished.isEmpty()) {
            unfinishedByTest = 0
            return
        }
        unfinishedByTest = finished.count { !it.shutdownForTest(drainScheduler) }
    }

    /** ViewModels of the last finished case whose scope was still alive when its teardown's bound expired. */
    fun viewModelsThatOutlivedTheirTeardownForTest(): Int = unfinishedByTest
}
