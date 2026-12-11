package com.naviveylin.auto.navigation

import android.os.SystemClock
import android.util.Log
import androidx.car.app.Screen
import androidx.car.app.ScreenManager
import androidx.car.app.Session
import com.naviveylin.auto.R
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.guidance.NavigationFailure
import com.naviveylin.core.guidance.RouteCalculation
import kotlinx.coroutines.CoroutineName
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import com.naviveylin.auto.host.ErrorScreen
import com.naviveylin.auto.host.SessionLog
import com.naviveylin.auto.host.guardedHostCall
import com.naviveylin.auto.host.CAR_HOST_DIAG_TAG
import com.naviveylin.auto.host.dismissErrorNotice
import com.naviveylin.auto.map.ErrorOverlayScreen
import com.naviveylin.auto.map.displayedCalculationPercent

internal fun NavigationSession.restoreDrivingMode() {
    if (sessionDestroyed) return
    val shouldRestore = freeDrivingRestore.shouldPush(
        isNavigating = navigationViewModel.state.value.isNavigating,
        freeDrivingActive = entryPoint.autoDrivingModeProvider().freeDrivingActive.value
    )
    if (!shouldRestore) return
    if (!hostGate.allowHostMutation()) {
        // Deferred, not consumed: the next started sync restores it.
        Log.d(NavigationSession.TAG, "session not started — free-driving restore deferred")
        return
    }
    freeDrivingRestore.recordPush(landed = false)
    SessionLog.push("FreeDrivingScreen (restore)")
    val landed = guardedHostCall("push FreeDrivingScreen (restore)") {
        carContext.getCarService(ScreenManager::class.java).push(FreeDrivingScreen(carContext, resolvedDark))
    }
    // Only a landed push consumes the session's one restore (spec:
    // car-host-fault-isolation — Host screen-stack mutations are balanced): consuming it
    // on a refused push loses the free-driving view for the rest of the session.
    freeDrivingRestore.recordPush(landed)
}
/**
 * A change of the route calculation in flight: show, update or remove the wait notice.
 *
 * The notice is a host mutation, so while the session is not started the gate defers the
 * sync (and owes it to the next start). A calculation that ended in the meantime is then
 * never shown — there is no notice for it to outlive
 * (spec: `route-calculation-feedback` — The car notice never outlives its calculation).
 */
internal fun NavigationSession.onCalculationChanged(calculation: RouteCalculation?) {
    if (!hostGate.allowHostMutation()) {
        Log.d(NavigationSession.TAG, "session not started — calculation notice sync deferred")
        return
    }
    applyCalculationNotice(calculation)
}

/**
 * Show, update or remove the notice for [calculation]. Host mutations are allowed here —
 * the caller checked the gate (the started sync and the observer both go through
 * [onCalculationChanged], the sync through a guarded call).
 */
internal fun NavigationSession.applyCalculationNotice(calculation: RouteCalculation?) {
    if (sessionDestroyed) return
    // A reroute runs with the navigation view on screen, and a pushed screen IS the displayed
    // template: the wait is the map surface's strip instead, however long the calculation runs
    // (spec: `auto/navigation-view` — Reroute keeps the navigation view on screen).
    if (calculationWaitOnSurface(navigationViewModel.state.value.isNavigating)) {
        cancelNoticeArm()
        return
    }
    if (calculation == null) {
        cancelNoticeArm()
        if (noticeIsStale(calculation, noticeShown = calculationNotice != null)) {
            scheduleCalculationNoticeRemoval()
        }
        return
    }
    // A notice for a live calculation must stay: a removal owed to the previous notice's
    // dwell would take it down (spec: `route-calculation-feedback` — One notice only).
    cancelNoticeDwell()
    // A new calculation replaces a failure the surface is still reporting, and clears it so a
    // successful retry leaves no stale report behind (spec: `route-calculation-feedback` — A
    // retried calculation clears the failure).
    cancelSurfaceFailureReport()
    val navState = navigationViewModel.state.value
    if (navState.failure != null) navigationViewModel.clearError()
    val notice = calculationNotice
    if (notice != null) {
        // A notice is up: update it instead of stacking a second screen (spec:
        // `route-calculation-feedback` — One notice only) — and only when the *displayed*
        // step changed, so a progressing calculation costs one push per 5 %, not one per
        // percent (design D5).
        val shown = calculation.percent
        if (!noticeNeedsUpdate(calculationNoticeBucket, shown)) return
        calculationNoticeBucket = displayedCalculationPercent(shown)
        notice.update(navigationViewModel.state.value.destinationName, shown)
        DiagnosticsLog.log(
            CAR_HOST_DIAG_TAG,
            "calculation notice update pct=$calculationNoticeBucket"
        )
        guardedHostCall("invalidate calculation notice") { notice.invalidate() }
        return
    }
    if (!needsNoticeArm(
            live = calculation,
            navigating = navState.isNavigating,
            noticeShown = false,
            armedToken = noticeArmToken,
            arming = noticeArmJob?.isActive == true
        )
    ) {
        return
    }
    cancelNoticeArm()
    val token = calculation.token
    noticeArmToken = token
    noticeArmJob = scope.launch(CoroutineName("calculation-notice-delay")) {
        delay(NavigationSession.CALCULATION_NOTICE_DELAY_MS)
        // Still the live calculation? The engine's state is the truth and the delay is only
        // ours, so a calculation that ended — or a newer one that superseded it — must not
        // raise this notice (spec: `route-calculation-feedback`).
        if (!noticeIsStillArmedFor(token, navigationViewModel.state.value.calculation)) {
            Log.d(NavigationSession.TAG, "calculation notice not shown: the wait is over")
            return@launch
        }
        pushCalculationNotice(calculation)
    }
}

internal fun NavigationSession.cancelNoticeArm() {
    noticeArmJob?.cancel()
    noticeArmJob = null
    noticeArmToken = null
}

/** Push the wait notice. Only called once the delay has elapsed for a live calculation. */
internal fun NavigationSession.pushCalculationNotice(calculation: RouteCalculation) {
    if (sessionDestroyed) return
    if (!hostGate.allowHostMutation()) {
        Log.d(NavigationSession.TAG, "session not started — calculation notice push deferred")
        return
    }
    if (!screenStack.needsCalculationNoticePush()) {
        // A notice landed while the delay ran (a previous push was deferred and re-applied):
        // update that one instead of pushing a second screen.
        applyCalculationNotice(navigationViewModel.state.value.calculation)
        return
    }
    val navState = navigationViewModel.state.value
    val notice = RouteCalculatingScreen(
        carContext = carContext,
        destinationName = navState.destinationName,
        percent = calculation.percent,
        // A reroute runs with guidance still live: it is neither cancelled nor popped away
        // from under the driver (spec: `auto/navigation-view` — Reroute keeps the navigation
        // view live under the notice; owner decision R2).
        cancellable = !navState.isNavigating,
        onCancel = { cancelCalculation() }
    )
    SessionLog.push("RouteCalculatingScreen")
    // A host-facing send is recorded like every other one (AGENTS.md diagnostics: the tag
    // HOST carries what the session sent the host) — this line is what makes the notice's
    // percentage verifiable on a device whose template tree no UI dump can see.
    calculationNoticeBucket = displayedCalculationPercent(calculation.percent)
    DiagnosticsLog.log(
        CAR_HOST_DIAG_TAG,
        "calculation notice push pct=$calculationNoticeBucket " +
            "cancellable=${!navState.isNavigating}"
    )
    val landed = guardedHostCall("push RouteCalculatingScreen") {
        carContext.getCarService(ScreenManager::class.java).push(notice)
    }
    // Only a landed push is recorded (spec: car-host-fault-isolation — Host screen-stack
    // mutations are balanced): a refused push must not claim a screen, and the next state
    // emission retries.
    if (landed) {
        calculationNotice = notice
        calculationNoticeShownAtMs = SystemClock.elapsedRealtime()
        screenStack.onCalculationNoticePushed(notice)
    }
}

/**
 * Remove the notice whose calculation is over — or owe its removal to the end of its minimum
 * visible dwell first, when the navigation view is what replaces it (spec:
 * `route-calculation-feedback` — A notice the navigation view replaces stays visible for a
 * minimum dwell).
 *
 * The navigation view is pushed on the `isNavigating` edge, i.e. *under* this notice, so the
 * removal is what reveals it: a route that arrives just after [NavigationSession.CALCULATION_NOTICE_DELAY_MS]
 * used to swap a screen the driver had seen for 443 ms (measured 2026-10-05). A cancellation
 * with no navigation view below the notice, and a failure whose error notice stands over none,
 * are not the navigation view replacing it — the driver's own answer and that error notice are
 * shown at once, so the dwell does not delay them. A failed **reroute** keeps the navigation
 * view live, so the dwell is owed there too: the error notice covers the notice on the same
 * emission and this job removes it behind the overlay.
 */
internal fun NavigationSession.scheduleCalculationNoticeRemoval() {
    val notice = calculationNotice ?: return
    val navigationLive = navigationViewModel.state.value.isNavigating
    val shownForMs = calculationNoticeShownAtMs
        ?.let { SystemClock.elapsedRealtime() - it }
        ?: 0L
    val remainingMs = calculationNoticeDwellRemainingMs(shownForMs, navigationLive)
    if (remainingMs <= 0L) {
        removeCalculationNotice()
        return
    }
    cancelNoticeDwell()
    Log.d(NavigationSession.TAG, "calculation notice dwell pending ms=$remainingMs")
    calculationNoticeDwellJob = scope.launch(CoroutineName("calculation-notice-dwell")) {
        delay(remainingMs)
        // Only the notice this job was armed for may be removed by it: a newer notice on the
        // stack is not this one's to take down.
        if (calculationNotice !== notice) return@launch
        removeCalculationNotice()
    }
}

internal fun NavigationSession.cancelNoticeDwell() {
    calculationNoticeDwellJob?.cancel()
    calculationNoticeDwellJob = null
}

/**
 * Report [failure] on the map surface for [NavigationSession.ERROR_DISPLAY_MS], then clear it: the report ends by
 * itself, with no tap and no host screen (spec: `route-calculation-feedback` — The failure notice
 * ends by itself). A newer failure restarts the window; a retried calculation cancels it through
 * [cancelSurfaceFailureReport].
 */
internal fun NavigationSession.scheduleSurfaceFailureReport(failure: NavigationFailure) {
    cancelSurfaceFailureReport()
    surfaceFailureShownAtMs = SystemClock.elapsedRealtime()
    DiagnosticsLog.log(CAR_HOST_DIAG_TAG, "calculation failure reported on the surface")
    surfaceFailureJob = scope.launch(CoroutineName("surface-failure-report")) {
        delay(NavigationSession.ERROR_DISPLAY_MS)
        val navState = navigationViewModel.state.value
        val elapsed = surfaceFailureShownAtMs
            ?.let { SystemClock.elapsedRealtime() - it }
            ?: NavigationSession.ERROR_DISPLAY_MS
        if (sessionDestroyed || !surfaceFailureReportElapsed(elapsed)) return@launch
        if (!navState.isNavigating || navState.failure !== failure) return@launch
        navigationViewModel.clearError()
        surfaceFailureShownAtMs = null
        DiagnosticsLog.log(CAR_HOST_DIAG_TAG, "calculation failure report end")
    }
}

internal fun NavigationSession.cancelSurfaceFailureReport() {
    surfaceFailureJob?.cancel()
    surfaceFailureJob = null
    surfaceFailureShownAtMs = null
}

/**
 * Abort the calculation the notice describes. The engine clears its state, and the synced
 * notice leaves through [applyCalculationNotice] — so the removal has exactly one path and
 * cannot leave a screen behind (spec: `route-calculation-feedback` — Cancelling a
 * calculation aborts it and releases its resources).
 */
internal fun NavigationSession.cancelCalculation() {
    guardedHostCall("cancel route calculation") { navigationViewModel.cancelAcquisition() }
}

/**
 * Remove the notice that is on the stack, or owe its removal to the next started period
 * (spec: car-host-fault-isolation — Bounded host-facing traffic while not visible).
 */
internal fun NavigationSession.removeCalculationNotice() {
    val notice = calculationNotice ?: return
    if (!hostGate.allowHostMutation()) {
        Log.d(NavigationSession.TAG, "session not started — calculation notice removal deferred")
        screenStack.onCalculationNoticeDismissalDeferred()
        return
    }
    val removed = guardedHostCall("remove RouteCalculatingScreen") {
        carContext.getCarService(ScreenManager::class.java).remove(notice)
    }
    if (removed) {
        calculationNotice = null
        calculationNoticeBucket = null
        calculationNoticeShownAtMs = null
        cancelNoticeDwell()
        screenStack.onCalculationNoticeDismissed(notice)
    }
}

/**
 * The notice's text for [failure]: the wording for its reason, and — where the cause is something
 * the map manager can fix — that the maps belong to the phone, because a car session must not launch
 * a phone screen (spec: `routing-failure-reporting` — A reason whose cause the user can act on offers
 * the action). The same reasoning the phone words its action with, stated instead of offered. The
 * wording itself is built by [failureNoticeText], which is asserted in RoutingFailureNoticeTest.
 */
internal fun NavigationSession.failureNoticeText(failure: NavigationFailure): String =
    failureNoticeText(
        context = carContext,
        failure = failure,
        mapsOnPhoneMessage = carContext.getString(R.string.car_failure_maps_on_phone)
    )

internal fun NavigationSession.showError(message: String) {
    if (sessionDestroyed) return
    if (!hostGate.allowHostMutation()) {
        Log.d(NavigationSession.TAG, "session not started — error screen deferred")
        return
    }
    Log.d(NavigationSession.TAG, "Showing error: $message")
    SessionLog.errorOverlay(message)

    val current = errorNotice
    if (current != null && !screenStack.needsErrorNoticePush()) {
        // A notice is already up: update it instead of stacking a second screen
        // (spec: car-host-fault-isolation — Host screen-stack mutations are balanced,
        // "Repeated errors").
        current.updateMessage(message)
        guardedHostCall("invalidate error notice") { current.invalidate() }
        scheduleErrorNoticeDismissal(current)
        return
    }

    val notice = ErrorOverlayScreen(carContext, message)
    val landed = guardedHostCall("push ErrorOverlayScreen") {
        carContext.getCarService(ScreenManager::class.java).push(notice)
    }
    if (landed) {
        errorNotice = notice
        screenStack.onErrorNoticePushed(notice)
        scheduleErrorNoticeDismissal(notice)
    }
}

/**
 * Auto-dismiss the error notice after [NavigationSession.ERROR_DISPLAY_MS] (spec:
 * car-host-fault-isolation — Host screen-stack mutations are balanced; design D5).
 *
 * Two rules, both of which the previous `popToRoot()` dismissal broke: the pop is
 * scoped to **this notice** (`ScreenManager.remove` — a `popToRoot` took the navigation
 * view down with it while the session still believed it was shown), and a mutation that
 * would run after the session stopped or ended is **discarded** (spec — Bounded
 * host-facing traffic while not visible, "Deferred mutation after the session ended").
 * The local error state is cleared either way, so a skipped host call cannot pin the
 * error.
 */
internal fun NavigationSession.scheduleErrorNoticeDismissal(notice: ErrorOverlayScreen) {
    errorDismissalJob?.cancel()
    errorDismissalJob = scope.launch(CoroutineName("error-dismissal")) {
        dismissErrorNotice(
            notice = notice,
            delayMs = NavigationSession.ERROR_DISPLAY_MS,
            // Unconditional: a skipped host call must not pin the error (design D5).
            clearLocalError = { navigationViewModel.clearError() },
            // Destroyed, or a newer notice took this one's place.
            isSessionUsable = { !sessionDestroyed && errorNotice === notice },
            // The gate's `started`, not `allowHostMutation()`: asking the gate here would
            // record a host sync owed for a dismissal that is deferred anyway.
            hostMutationAllowed = { hostGate.started },
            removeNotice = { target ->
                guardedHostCall("remove ErrorOverlayScreen") {
                    carContext.getCarService(ScreenManager::class.java)
                        .remove(target as ErrorOverlayScreen)
                }
            },
            onRemoved = {
                errorNotice = null
                screenStack.onErrorNoticeDismissed(notice)
            },
            onDeferred = {
                // No host call while the session is not started; the removal is owed to
                // the next started sync.
                screenStack.onErrorNoticeDismissalDeferred()
                Log.d(NavigationSession.TAG, "session not started — error notice dismissal deferred")
            },
            onSkipped = { reason -> Log.d(NavigationSession.TAG, "error notice dismissal skipped: $reason") }
        )
    }
}

    /** Surface an actionable error (with Retry) on top of the root screen. */
internal fun NavigationSession.showStartupFailure(message: String) {
        if (sessionDestroyed) return
        if (!hostGate.allowHostMutation()) {
            // Backgrounded: no visible screen to show it on. The failure is recorded in
            // the diagnostics log; the retry affordance is not needed off-screen.
            DiagnosticsLog.log(SessionLog.SESSION_TAG, "Startup failure while backgrounded: $message")
            return
        }
        DiagnosticsLog.log(SessionLog.SESSION_TAG, "Showing ErrorScreen: $message")
        guardedHostCall("push ErrorScreen (startup failure)") {
            carContext.getCarService(ScreenManager::class.java)
                .push(ErrorScreen(carContext, message, onRetry = { retryStartup() }))
        }
    }

    /** Retry after [ErrorScreen]: reset state and re-attempt warmup. */
internal fun NavigationSession.retryStartup() {
        if (sessionDestroyed) return
        SessionLog.retry()
        val landed = guardedHostCall("popToRoot (startup retry)") {
            carContext.getCarService(ScreenManager::class.java).popToRoot()
        }
        if (landed) {
            screenStack.onRootPopped()
            navigationScreen = null
            // The stack is back at the root: a still-active free-driving mode may be
            // restored again (spec: auto/free-driving — Free-driving restore is idempotent).
            // Only when the pop landed — otherwise the previous free-driving view is still
            // on the stack and a second push would stack two of them.
            freeDrivingRestore.reset()
        }
        startWarmup()
    }


    /** Show the one failure a state emission raised, or hand it to the map surface it belongs on. */
internal fun NavigationSession.showCarFailure(failure: NavigationFailure?) {
        if (failure == null) return
        val navState = navigationViewModel.state.value
        if (calculationFailureShownOnSurface(navState.isNavigating, failure.reason)) {
            // A failed reroute is reported on the map surface, never in a pane over
            // the navigation view (spec: `route-calculation-feedback` — A failed
            // route calculation during navigation is reported on the map surface).
            scheduleSurfaceFailureReport(failure)
        } else {
            showError(failureNoticeText(failure))
        }
    }

