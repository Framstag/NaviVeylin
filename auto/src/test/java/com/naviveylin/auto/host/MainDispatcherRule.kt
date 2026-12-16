package com.naviveylin.auto.host

import android.os.Looper
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.rules.TestWatcher
import org.junit.runner.Description
import org.robolectric.Shadows

/**
 * JUnit rule that replaces [Dispatchers.Main] with a [StandardTestDispatcher]
 * for the duration of a test (same rule as the app module's
 * `com.naviveylin.test.MainDispatcherRule`).
 *
 * Pass the same dispatcher to `runTest(rule.dispatcher)` and to the
 * `mainDispatcher` / `ioDispatcher` constructor parameters of the class under
 * test so that the test body and background work share ONE
 * [kotlinx.coroutines.test.TestCoroutineScheduler]. That makes
 * `advanceUntilIdle` / `advanceTimeBy` control all coroutine work — including
 * `debounce` timers — instead of racing real thread pools.
 *
 * [finished] also stops the screens the case built ([ScreenUnderTestRegistry]): every car screen is a scope that
 * keeps dispatching through Main (spec `unit-test-suite-runtime` — A finished case's screen is joined before Main
 * is restored), so its queued dispatch must not race this rule's `setMain` in the next case.
 */
@OptIn(ExperimentalCoroutinesApi::class)
class MainDispatcherRule(
    val dispatcher: TestDispatcher = StandardTestDispatcher()
) : TestWatcher() {

    override fun starting(description: Description) {
        Dispatchers.setMain(dispatcher)
    }

    override fun finished(description: Description) {
        // Cancel and join the screens of the finished case, completing the work they queued on this rule's
        // scheduler *before* Main is restored — `resetMain()` on the same thread would otherwise overlap a
        // dispatch that a real thread of the previous case is still issuing. The drain is re-run by the join, so
        // it completes both queues a cancelled screen's last resumption can wait in: this rule's scheduler and
        // Robolectric's paused main looper.
        ScreenUnderTestRegistry.shutdownAll {
            dispatcher.scheduler.advanceUntilIdle()
            runCatching { Shadows.shadowOf(Looper.getMainLooper()).idle() }
        }
        Dispatchers.resetMain()
    }
}
