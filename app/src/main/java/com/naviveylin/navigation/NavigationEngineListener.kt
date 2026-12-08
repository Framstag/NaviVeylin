package com.naviveylin.navigation

import android.content.Context
import android.util.Log
import com.framstag.libosmscout.client.LaneTurn
import com.framstag.libosmscout.client.NavigationListener
import com.framstag.libosmscout.client.NavigationPosition
import com.framstag.libosmscout.client.RouteStep
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.guidance.guidanceStep
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.guidance.SurfaceOrigin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.naviveylin.feature.navigation.VoiceAnnouncementKind
import com.naviveylin.feature.navigation.VoiceAnnouncementOutcome
import com.naviveylin.feature.navigation.VoiceAnnouncementReason
import com.naviveylin.feature.navigation.voiceAnnouncementLine
import com.naviveylin.feature.navigation.nextStepIndex
import com.naviveylin.feature.navigation.distanceToPolyline

internal fun NavigationEngine.createListener(): NavigationListener {
    return object : NavigationListener {
        override fun onPositionEstimate(position: NavigationPosition) {
            scope.launch(Dispatchers.Main) {
                val now = timeSource.nowMillis()
                when (position.state) {
                    com.framstag.libosmscout.client.NavigationState.EstimateInTunnel,
                    com.framstag.libosmscout.client.NavigationState.NoGpsSignal ->
                        lastTunnelOrNoSignalTime = now
                    com.framstag.libosmscout.client.NavigationState.OnRoute -> lastOnRouteTime = now
                    else -> {}
                }
                _state.update { it.copy(position = position) }
                _positionFlow.value = position
                updateRoadInfoFromPosition(position)
            }
        }

        override fun onLaneUpdate(
            oneway: Boolean, count: Int, suggested: Boolean,
            suggestedFrom: Int, suggestedTo: Int, turn: String,
            turns: Array<LaneTurn>
        ) {
            scope.launch(Dispatchers.Main) {
                _state.update { it.copy(
                    laneOneway = oneway,
                    laneCount = count,
                    laneSuggested = suggested,
                    laneSuggestedFrom = suggestedFrom,
                    laneSuggestedTo = suggestedTo,
                    laneTurns = turns.toList()
                ) }
            }
        }

        override fun onNextRouteStep(step: RouteStep) {
            scope.launch(Dispatchers.Main) {
                val announced = guidanceStep(step)
                val idx = nextStepIndex(
                    _state.value.steps,
                    _state.value.currentStepIndex,
                    announced
                )
                logRoundaboutStep(announced)
                _state.update { it.copy(
                    nextStep = announced,
                    currentStepIndex = idx
                ) }
            }
        }

        override fun onRouteSteps(steps: Array<RouteStep>) {
            scope.launch(Dispatchers.Main) {
                _state.update { it.copy(
                    steps = steps.toList(),
                    currentStepIndex = 0,
                    isRerouting = false,
                    isOffRoute = false
                ) }
                // Back on a route: the next departure is announced again (spec: `voice-guidance`
                // — A departure from the planned route is announced once).
                offRouteAnnouncement.rearm()
                if (steps.isNotEmpty()) {
                    val list = steps.toList()
                    _state.update { it.copy(nextStep = guidanceStep(list[0])) }
                }
            }
        }

        override fun onArrivalEstimate(arrivalEstimate: Long, remainingDistance: Double) {
            scope.launch(Dispatchers.Main) {
                _state.update { it.copy(
                    etaMillis = arrivalEstimate,
                    remainingDistance = remainingDistance
                ) }
            }
        }

        override fun onCurrentSpeed(speedKmH: Double) {
            scope.launch(Dispatchers.Main) {
                // Spike-filtered; native sends negative when unknown — normalize to NaN.
                val filtered = speedSpikeFilter.filter(speedKmH)
                _state.update { it.copy(
                    currentSpeedKmH = filtered.takeIf { it >= 0.0 } ?: Double.NaN
                ) }
            }
        }

        override fun onMaxAllowedSpeed(maxSpeedKmH: Double) {
            scope.launch(Dispatchers.Main) {
                // Native engine sends negative when unknown — normalize to NaN.
                _state.update { it.copy(
                    maxSpeedKmH = maxSpeedKmH.takeIf { it > 0.0 } ?: Double.NaN
                ) }
            }
        }

        override fun onVoiceInstruction(samples: IntArray) {
            scope.launch(Dispatchers.Main) {
                // A sample that races the end of a session must not speak after the stop hook
                // (spec: `voice-guidance` — A voice instruction after navigation stops is silent).
                if (!_state.value.isNavigating) return@launch
                val settings = settingsStorage.load()
                val gpsState = voiceGuidance.gpsStateOf(samples)
                if (gpsState != null) {
                    // GPS announcements are one shared switch, off by default, independent of the
                    // surface's voice switch (spec: `voice-guidance` — GPS announcements are one
                    // shared switch; The spoken GPS wording follows the same rule on both surfaces).
                    if (!settings.announceGpsState) {
                        DiagnosticsLog.log(
                            NavigationEngine.VOICE_TAG,
                            voiceAnnouncementLine(
                                VoiceAnnouncementKind.GPS,
                                sessionOrigin,
                                VoiceAnnouncementOutcome.SUPPRESSED,
                                VoiceAnnouncementReason.GPS_SWITCH_OFF
                            )
                        )
                        return@launch
                    }
                    holdGpsState(gpsState, samples)
                } else {
                    // Turns follow the switch of the surface that started this session
                    // (spec: `voice-guidance` — The voice switch is per surface).
                    val enabled = when (sessionOrigin) {
                        SurfaceOrigin.CAR -> settings.autoVoiceGuidanceEnabled
                        else -> settings.voiceGuidanceEnabled
                    }
                    if (!enabled) {
                        DiagnosticsLog.log(
                            NavigationEngine.VOICE_TAG,
                            voiceAnnouncementLine(
                                VoiceAnnouncementKind.TURN,
                                sessionOrigin,
                                VoiceAnnouncementOutcome.SUPPRESSED,
                                VoiceAnnouncementReason.VOICE_SWITCH_OFF
                            )
                        )
                        return@launch
                    }
                    voiceGuidance.announce(samples, spokenDestination())
                    DiagnosticsLog.log(
                        NavigationEngine.VOICE_TAG,
                        voiceAnnouncementLine(
                            VoiceAnnouncementKind.TURN,
                            sessionOrigin,
                            VoiceAnnouncementOutcome.SPOKEN
                        )
                    )
                }
            }
        }

        override fun onTargetReached(bearing: Double, distance: Double) {
            // The arrival of the destination (spec: `navigation-engine` — Arrival is part
            // of the shared navigation state). The native engine reports it on every fix
            // inside its approach radius, so the write is guarded against the two cases
            // where it would be wrong or wasteful: a report that arrives after the session
            // was already stopped, and a repeat of a fact the state already carries.
            scope.launch(Dispatchers.Main) {
                if (!_state.value.isNavigating || _state.value.hasReachedDestination) return@launch
                _state.update { it.copy(hasReachedDestination = true) }
                Log.d(NavigationEngine.TAG, "onTargetReached: destination reached")
            }
        }

        override fun onRerouteRequest(
            lat: Double, lon: Double, bearing: Double, destLat: Double, destLon: Double
        ) {
            scope.launch(Dispatchers.Main) {
                val now = timeSource.nowMillis()

                // Ignore reroute requests shortly after tunnel / no-GPS state or
                // with poor GPS accuracy. Native PositionAgent estimates in
                // tunnel; when GPS returns it may briefly report OffRoute due to
                // a noisy fix. Don't treat that as a real deviation
                // (spec: reroute-trigger — Noise guards preserved).
                val recentTunnelOrNoSignal = now - lastTunnelOrNoSignalTime < NavigationEngine.TUNNEL_REROUTE_GUARD_MS
                val poorAccuracy = lastGpsAccuracy < 0 || lastGpsAccuracy > NavigationEngine.MAX_REROUTE_ACCURACY
                if (recentTunnelOrNoSignal || poorAccuracy) {
                    Log.d(
                        NavigationEngine.TAG,
                        "onRerouteRequest: ignored, tunnel/no-signal=$recentTunnelOrNoSignal " +
                                "poorAccuracy=$poorAccuracy"
                    )
                    rerouteGate.reset()
                    return@launch
                }

                // A reached destination is not re-acquired (spec: `reroute-trigger` — A reached
                // destination is not re-acquired). The fact belongs to the session's destination and
                // `confirmReroute` keeps that one over the request's, so an accepted report here only
                // re-acquires the destination the driver already reached — the "turn around" of a driver
                // looking for a parking spot. A new navigation clears the fact and restores this path.
                if (_state.value.hasReachedDestination) {
                    Log.d(NavigationEngine.TAG, "onRerouteRequest: ignored, destination already reached")
                    rerouteGate.reset()
                    return@launch
                }

                if (rerouteGate.needsDeviation()) {
                    // First report of an episode: compute the deviation for the
                    // fast path. Pure math on Dispatchers.Default; the decision
                    // resumes on Main.
                    val lats = _state.value.routeLats
                    val lons = _state.value.routeLons
                    scope.launch(dispatchers.compute) {
                        val deviation = if (lats != null && lons != null) {
                            distanceToPolyline(lat, lon, lats, lons)
                        } else {
                            Double.NaN
                        }
                        withContext(Dispatchers.Main) {
                            if (rerouteGate.onRequest(deviation)) {
                                confirmReroute(
                                    lat, lon, destLat, destLon,
                                    deviationMeters = deviation,
                                    confirmElapsedMs = rerouteGate.lastConfirmElapsedMs
                                )
                            }
                        }
                    }
                } else {
                    if (rerouteGate.onRequest(null)) {
                        confirmReroute(
                            lat, lon, destLat, destLon,
                            deviationMeters = null,
                            confirmElapsedMs = rerouteGate.lastConfirmElapsedMs
                        )
                    }
                }
            }
        }

        override fun onError(message: String) {
            scope.launch(Dispatchers.Main) {
                Log.e(NavigationEngine.TAG, "Navigation error: $message")
            }
        }
    }
}
