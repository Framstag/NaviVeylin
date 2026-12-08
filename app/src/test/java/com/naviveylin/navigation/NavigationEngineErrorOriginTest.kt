package com.naviveylin.navigation

import com.naviveylin.feature.navigation.*
import com.naviveylin.core.guidance.navigationFailureOf
import com.naviveylin.core.guidance.phoneFailureOf
import com.naviveylin.core.guidance.routeLengthMeters

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.core.runtime.EngineDispatchers
import com.naviveylin.core.guidance.FailureReason
import com.naviveylin.core.guidance.SurfaceOrigin
import com.naviveylin.location.LocationService
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.test.engineUnderTest

/**
 * Errors carry the surface that caused them (spec: `navigation-engine` — Errors
 * carry the surface that caused them; design D4): a car-attributed error is
 * presented on the car and not on the phone, an engine-wide error reaches every
 * surface.
 *
 * Runs under Robolectric with the default sandbox (AGENTS.md classloader rule for
 * the JNI stub `.so`).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class NavigationEngineErrorOriginTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var engine: NavigationEngine

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    /**
     * The engine's off-main work runs on this pair, so a case drains it instead of polling (spec:
     * `unit-test-suite-runtime` — Awaiting state, not a deadline).
     */
    private val computeDispatcher = StandardTestDispatcher()
    private val ioDispatcher = StandardTestDispatcher()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        engine = engineUnderTest(
            { client },
            LocationService(context),
            context,
            dispatchers = EngineDispatchers(computeDispatcher, ioDispatcher)
        )
    }

    @Test
    fun carErrorIsPresentedOnTheCarOnly() = runTest(mainDispatcherRule.dispatcher) {
        engine.reportError("No matching location found", SurfaceOrigin.CAR)

        val state = engine.state.value
        // A producer that words its own failure keeps that wording (spec: `routing-failure-reporting` —
        // its surface-specific-wording scenario): it travels as the failure's own message.
        assertEquals("No matching location found", state.failure?.surfaceMessage)
        assertEquals(SurfaceOrigin.CAR, state.failure?.origin)
        assertTrue("the car presents it", state.failureAppliesTo(SurfaceOrigin.CAR))
        assertFalse("the phone does not", state.failureAppliesTo(SurfaceOrigin.PHONE))
    }

    @Test
    fun phoneErrorIsPresentedOnThePhoneOnly() = runTest(mainDispatcherRule.dispatcher) {
        engine.reportError("Route panel failure", SurfaceOrigin.PHONE)

        val state = engine.state.value
        assertTrue("the phone presents it", state.failureAppliesTo(SurfaceOrigin.PHONE))
        assertFalse("the car does not", state.failureAppliesTo(SurfaceOrigin.CAR))
    }

    @Test
    fun engineErrorReachesEverySurface() = runTest(mainDispatcherRule.dispatcher) {
        engine.reportError("Route calculation failed. Try again.", SurfaceOrigin.ENGINE)

        val state = engine.state.value
        assertTrue("every surface presents an engine error",
            state.failureAppliesTo(SurfaceOrigin.PHONE) && state.failureAppliesTo(SurfaceOrigin.CAR))
    }

    @Test
    fun originlessErrorIsTreatedAsEngineWide() = runTest(mainDispatcherRule.dispatcher) {
        // A producer that does not set an origin must not be silently hidden: the failure's own origin
        // decides, and its default is engine-wide.
        val state = com.naviveylin.core.guidance.NavigationState(
            failure = com.naviveylin.core.guidance.NavigationFailure(
                reason = com.naviveylin.core.guidance.FailureReason.UNKNOWN
            )
        )
        assertTrue(state.failureAppliesTo(SurfaceOrigin.PHONE))
        assertTrue(state.failureAppliesTo(SurfaceOrigin.CAR))
    }

    @Test
    fun clearErrorClearsTheOriginToo() = runTest(mainDispatcherRule.dispatcher) {
        engine.reportError("No matching location found", SurfaceOrigin.CAR)
        engine.clearError()

        assertNull("no message survives", engine.state.value.failure)
        assertNull("no origin survives", engine.state.value.failure?.origin)
        assertFalse(engine.state.value.failureAppliesTo(SurfaceOrigin.CAR))
    }

    @Test
    fun failedRouteCalculationRaisesAnEngineError() = runTest(mainDispatcherRule.dispatcher) {
        val engine = engineUnderTest(
            {
                FakeOSMScoutClient().apply {
                    routeToDeliver = null
                    deliverRouteError = "Route calculation failed. Try again."
                }
            },
            LocationService(context),
            context,
            dispatchers = EngineDispatchers(computeDispatcher, ioDispatcher)
        )

        engine.acquire(52.5200, 13.4050, 52.5300, 13.4100, Vehicle.CAR)

        // Drain the injected schedulers instead of waiting on the wall clock (spec:
        // `unit-test-suite-runtime` — Awaiting state, not a deadline).
        repeat(2) {
            computeDispatcher.scheduler.advanceUntilIdle()
            ioDispatcher.scheduler.advanceUntilIdle()
            mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        }
        assertEquals(FailureReason.UNKNOWN, engine.state.value.failure?.reason)
        assertEquals("Route calculation failed. Try again.", engine.state.value.failure?.detail)
        assertEquals(SurfaceOrigin.ENGINE, engine.state.value.failure?.origin)
        assertFalse("no navigation started", engine.state.value.isNavigating)
    }
}
