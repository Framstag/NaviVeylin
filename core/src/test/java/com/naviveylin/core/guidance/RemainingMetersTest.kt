package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteStep
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * The distance a surface shows for a live step (spec: `next-turn-overlay` — Distance display; spec:
 * `next-turn-overlay` — An unpublished live distance is not a fabricated zero; spec:
 * `auto/navigation-view` — Current and next step in host instruction panel). A step whose live
 * `remainingDistance` the engine has not reported carries no distance, and a surface SHALL NOT render that
 * as a frozen `0 m` while the manoeuvre is still ahead: the step's own leg distance is the distance to its
 * manoeuvre that the route list already shows. A distance the engine has published is shown unchanged — a
 * known `0.0` is a manoeuvre at hand, never an absent value.
 *
 * Plain JUnit — no Robolectric, no JNI stub involved.
 */
class RemainingMetersTest {

    @Test
    fun `a known live remaining distance is used as published`() {
        val step = RouteStep().apply {
            remainingDistance = 12.0
            legDistance = 40.0
        }

        assertEquals(12.0, step.remainingMeters, 0.0)
    }

    @Test
    fun `an absent live distance falls back to the step's own leg distance, never 0 m`() {
        val step = RouteStep().apply {
            legDistance = 40.0
        }

        assertEquals(40.0, step.remainingMeters, 0.0)
    }

    @Test
    fun `a NaN live distance falls back to the step's own leg distance, never 0 m`() {
        val step = RouteStep().apply {
            remainingDistance = Double.NaN
            legDistance = 40.0
        }

        assertEquals(40.0, step.remainingMeters, 0.0)
    }

    @Test
    fun `a known zero live distance is shown as zero, not replaced by the leg distance`() {
        val step = RouteStep().apply {
            remainingDistance = 0.0
            legDistance = 40.0
        }

        assertEquals(0.0, step.remainingMeters, 0.0)
    }
}
