package com.naviveylin.auto.navigation

import android.content.Intent
import android.content.res.Configuration
import android.util.Log
import androidx.car.app.Screen
import androidx.car.app.ScreenManager
import androidx.car.app.Session
import androidx.car.app.navigation.NavigationManager
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import com.naviveylin.auto.R
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.platform.DeepLinkParser
import com.naviveylin.core.platform.DeepLinkResult
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.guidance.NavigationFailure
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.port.NavigationViewModel
import com.naviveylin.core.runtime.ShortLinkResolver
import com.naviveylin.core.guidance.SurfaceOrigin
import com.naviveylin.core.platform.stringResolver
import dagger.hilt.android.EntryPointAccessors
import java.io.File
import kotlinx.coroutines.CoroutineName
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import com.naviveylin.auto.host.carSessionScope
import com.naviveylin.auto.host.SessionScreenStack
import com.naviveylin.auto.host.SessionHostGate
import com.naviveylin.auto.host.SessionLog
import com.naviveylin.auto.host.guardedHostCall
import com.naviveylin.auto.host.SESSION_DIAG_TAG
import com.naviveylin.auto.host.ErrorScreen
import com.naviveylin.auto.host.CarHardwareModelSource
import com.naviveylin.auto.host.ChosenVehicle
import com.naviveylin.auto.host.ChosenVehicleRecord
import com.naviveylin.auto.host.carSurfaceOf
import com.naviveylin.auto.host.headUnitIdOf
import com.naviveylin.core.vehicle.CarSurface
import com.naviveylin.core.vehicle.SelectionLog
import com.naviveylin.core.vehicle.VehicleSelection
import com.naviveylin.core.vehicle.VehicleStoreCodec
import com.naviveylin.auto.host.readDeepLinkPayload
import com.naviveylin.auto.host.deepLinkAction
import com.naviveylin.auto.host.DeepLinkAction
import com.naviveylin.auto.map.ErrorOverlayScreen
import com.naviveylin.auto.map.MapScreen
import com.naviveylin.auto.favourites.FAVORITES_FILE

/**
 * Android Auto session that manages the screen stack.
 * The stack root is always the browse-map [MapScreen] (design D1 — the root
 * cannot be popped, so a transient-mode view must never be rooted);
 * [NavigationScreen] is pushed while navigation is active, free driving on
 * demand. Displays the failures from [NavigationState.failure] that concern the car as temporary
 * overlays, worded from their reason.
 *
 * Handles phone → car deep links ([DeepLinkParser]) in [onCreateScreen] and
 * [onNewIntent], starting navigation to the parsed destination.
 *
 * Startup hardening:
 * - Heavy initialization (Hilt entry point + native [OSMScoutClient] singleton)
 *   runs in the background ([startWarmup]) so the host gets a responsive session;
 *   the root screen ([RootScreen]/[NavigationScreen]) is shown immediately and
 *   does not block on the native client (only the map screen uses it).
 * - Host callbacks are guarded: failures surface as [ErrorScreen] with Retry
 *   rather than killing the process.
 * - The root screen is always the real one: a transient loading screen was never
 *   a viable root because androidx.car.app 1.7 [ScreenManager] refuses to pop
 *   the root screen, so any later popToRoot() would re-reveal the stale
 *   loading template and wedge the session on it forever.
 * - Warmup is time-boxed ([WARMUP_TIMEOUT_MS]): a stuck native client build
 *   must never block the session; on timeout the session surfaces
 *   [ErrorScreen] with the last completed warmup step.
 */
class NavigationSession : Session() {

    /**
     * The session's own scope, with the car-facing fault handler (spec:
     * car-host-fault-isolation — No fault escapes into the host path; design D3/D7): the
     * observers, the trip publisher and the screen-stack mutations run here, and an
     * exception from any of them would otherwise reach the main thread's uncaught handler
     * and kill the process.
     */
    internal val scope = carSessionScope()
    private var observeJob: Job? = null
    private var errorJob: Job? = null
    private var tripJob: Job? = null
    private var noticeJob: Job? = null
    private var warmupJob: Job? = null
    internal var errorDismissalJob: Job? = null
    internal var navigationScreen: NavigationScreen? = null

    /**
     * Screen-stack bookkeeping (spec: car-host-fault-isolation — Host screen-stack
     * mutations are balanced; design D4). [showNavigationScreen] skips the push while the
     * navigation view is up — the screen re-renders from its own state collector, so a
     * navigation restart needs no duplicate screen. The record follows the mutation that
     * succeeded, never the attempt: recording a refused push would make this early-return
     * forever. [ScreenManager] exposes no public top-screen getter, hence the flag.
     */
    internal val screenStack = SessionScreenStack()

    /**
     * The error notice currently on the stack, or null. Held so the dismissal removes
     * exactly this screen (`ScreenManager.remove`) instead of popping the stack back to
     * the root — which used to take the navigation view down with it (design D5).
     */
    internal var errorNotice: ErrorOverlayScreen? = null

    /**
     * The route-calculation wait notice on the stack, or null (spec:
     * `route-calculation-feedback` — Car wait notice while a route is being calculated).
     * Held so the removal names exactly this screen and a stale removal cannot take a
     * newer notice down (design D5).
     */
    internal var calculationNotice: RouteCalculatingScreen? = null

    /**
     * The percentage step the notice currently displays, or null while no notice is up. Kept so a
     * percent change *inside* the same 5 % step costs no host push (design D5).
     */
    internal var calculationNoticeBucket: Int? = null

    /**
     * The delay that keeps a fast route from flashing a screen, and the calculation token it
     * was armed for: a calculation that ends (or is superseded) before the delay elapses
     * never raises a notice.
     */
    internal var noticeArmJob: Job? = null
    internal var noticeArmToken: Long? = null

    /**
     * When the notice on the stack was pushed (monotonic), or null while no notice is up: its
     * minimum visible dwell is measured from here (spec: `route-calculation-feedback` — A notice
     * the navigation view replaces stays visible for a minimum dwell).
     */
    internal var calculationNoticeShownAtMs: Long? = null

    /** The removal owed to the end of the notice's minimum visible dwell, while one is pending. */
    internal var calculationNoticeDwellJob: Job? = null

    /**
     * The pending end of a calculation-failure report drawn on the map surface (spec:
     * `route-calculation-feedback` — The failure notice ends by itself). One job, cancelled by a
     * retried calculation, a session end and nothing else.
     */
    internal var surfaceFailureJob: Job? = null

    /** When the surface's failure report was raised (monotonic), while one is showing. */
    internal var surfaceFailureShownAtMs: Long? = null

    @Volatile
    internal var sessionDestroyed = false

    @Volatile
    private var warmupCompleted = false

    /**
     * Host-mutation gate (spec: car-host-fault-isolation — Bounded host-facing traffic
     * while not visible): the session's observers keep running while the app is
     * backgrounded (guidance and trip metadata must keep updating), but the host state
     * is only mutated while the session is started.
     */
    internal val hostGate = SessionHostGate()

    /**
     * At-most-once bookkeeping for the free-driving restore (spec: auto/free-driving —
     * Free-driving restore is idempotent): [restoreDrivingMode] runs from two session
     * paths and the free-driving flag survives a session destroy, so the push must be
     * consumed once per session.
     */
    internal val freeDrivingRestore = FreeDrivingRestoreGate()

    @Volatile
    private var lastWarmupStep: String = "warmup not started"

    /** Wall clock at Session construction — anchors all elapsed-time logs. */
    private val sessionStartMs: Long = System.currentTimeMillis()

    private var pendingIntent: Intent? = null

    /**
     * Host day/night state (head unit decides; phone system mode is NOT the
     * source). Lazy: [CarContext] is only available after the framework calls
     * [Session.configure] — accessing it in a property initializer crashes.
     * Initialized from [CarContext.isDarkMode] (false until the host sends
     * configuration) and corrected by [onCarConfigurationChanged]. Screens
     * collect this to push the stylesheet `daylight` flag.
     */
    private val _hostDark: MutableStateFlow<Boolean> by lazy {
        MutableStateFlow(carContext.isDarkMode())
    }
    val hostDark: StateFlow<Boolean> by lazy { _hostDark.asStateFlow() }

    /**
     * Shared dark mode preference ("ON"/"OFF"/"AUTOMATIC") driving the car
     * rendering, seeded from persisted settings at session start (default
     * AUTOMATIC until then / on load failure). Updated by
     * [PreferencesScreen] via [updateDarkModePreference].
     */
    private val _darkModePref: MutableStateFlow<String> by lazy {
        MutableStateFlow("AUTOMATIC")
    }

    /**
     * Resolved dark presentation for the car map screens: **ON** forces dark,
     * **OFF** forces light, **AUTOMATIC** follows the host day/night signal
     * (see [hostDark]). Screens collect this instead of [hostDark] so the
     * shared dark mode preference takes effect on the car (spec:
     * auto/preferences — dark mode preference applies to car rendering).
     */
    val resolvedDark: StateFlow<Boolean> by lazy {
        combine(_hostDark, _darkModePref) { hostDark, pref ->
            resolveCarDark(pref, hostDark)
        }.stateIn(scope, SharingStarted.Eagerly, carContext.isDarkMode())
    }

    /** Feed the current dark mode preference into [resolvedDark]. */
    fun updateDarkModePreference(pref: String) {
        if (_darkModePref.value != pref) {
            _darkModePref.value = pref
        }
    }

    override fun onCarConfigurationChanged(configuration: Configuration) {
        super.onCarConfigurationChanged(configuration)
        val dark = isNightUiMode(configuration)
        if (_hostDark.value != dark) {
            SessionLog.hostDarkChanged(dark)
            _hostDark.value = dark
        }
    }

    /** Set once the AA location source has been started (guards [entryPoint] in onDestroy). */
    @Volatile
    private var locationStarted = false

    init {
        SessionLog.sessionCreated()
        // Seed the shared dark mode preference for the car rendering; best
        // effort — AUTOMATIC stays the value until the load completes.
        scope.launch(CoroutineName("dark-mode-preference")) {
            runCatching { entryPoint.autoSettingsProvider().load().darkMode }
                .onSuccess { updateDarkModePreference(it) }
                .onFailure { Log.w(TAG, "dark mode preference load failed — default AUTOMATIC", it) }
        }
        // The vehicle this session presents (spec: `vehicle-profile` — "A car session selects the
        // vehicle the car identifies"): chosen once per session from the host's model, or from this
        // surface's fallback, on the main dispatcher and with its own confinement — a refused host call
        // must cost the vehicle, never the session (design D6/D7, `DesignCrossVariant.md` §8c).
        scope.launch(CoroutineName("vehicle-selection")) {
            runCatching { selectVehicle() }
                .onFailure { Log.w(TAG, "vehicle selection failed", it) }
        }
        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onStart(owner: LifecycleOwner) {
                // Each lifecycle step is confined on its own (spec: car-host-fault-isolation —
                // No fault escapes into the host path, "Session lifecycle callback throws"):
                // the car-app library dispatches these on the app's main thread and rethrows
                // an escaping exception there, and a failed registration must not skip the
                // host sync that follows it.
                //
                // The car-app host keeps ONE surface callback per app: registering it
                // per session (not per screen) is what stops a screen transition from
                // re-delivering the surface, and it is why no screen releases a
                // surface another screen draws through (spec: car-host-fault-isolation
                // — Single-owner car surface; design D1).
                guardedHostCall("register car surface callback", tag = SESSION_DIAG_TAG) {
                    surfaceHost().startSession(carContext)
                }
                // The phone surface is told that a car session is live (spec:
                // `car-session-presence`) — informational only, confined like every other
                // lifecycle step (the library rethrows on the main thread), and routed
                // through the seam a host-free case drives.
                publishCarSessionPresenceOnStart(presence = ::carSessionPresence)
                SessionLog.push("car session presence: live")
                SessionLog.push("surface callback registered")
                // A transition that happened while the session was stopped is applied
                // once now (spec: car-host-fault-isolation — Bounded host-facing traffic
                // while not visible).
                var syncOwed = false
                guardedHostCall("host gate onSessionStart", tag = SESSION_DIAG_TAG) {
                    syncOwed = hostGate.onSessionStart()
                }
                if (syncOwed) {
                    SessionLog.push("host sync after background")
                    syncHostWithCurrentState()
                }
            }

            override fun onStop(owner: LifecycleOwner) {
                // Host mutations (screen push/pop, template refresh, host navigation
                // state) are deferred from here on. Confined like every lifecycle step:
                // this runs inside the library's dispatch, which rethrows on the main thread.
                guardedHostCall("host gate onSessionStop", tag = SESSION_DIAG_TAG) {
                    hostGate.onSessionStop()
                }
            }

            override fun onDestroy(owner: LifecycleOwner) {
                SessionLog.destroyed()
                if (warmupJob?.isActive == true) {
                    SessionLog.warmupCancelled()
                }
                // Every cleanup step is confined separately (spec: car-host-fault-isolation —
                // "Session lifecycle callback throws"): one failing step must not skip the
                // steps after it, and none of them may escape into the library's dispatch.
                if (locationStarted) {
                    guardedHostCall("stop location source", tag = SESSION_DIAG_TAG) {
                        entryPoint.autoLocationProvider().stop()
                    }
                }
                // Clear the presence signal: the session is gone, and a stale "live"
                // value must not outlive it (spec: `car-session-presence`). Same seam as
                // the start publish, in the clearing direction.
                publishCarSessionPresenceOnDestroy(presence = ::carSessionPresence)
                SessionLog.push("car session presence: ended")
                // The car's preferences root names the live session's vehicle, so the record ends with
                // the session (design D7/D9). In memory only: no host call, and nothing to confine.
                ChosenVehicleRecord.publish(null)
                // NavigationManager cleanup (may be mid-navigation; the
                // controller never throws). Only if it was ever created.
                guardedHostCall("navigation manager destroy", tag = SESSION_DIAG_TAG) {
                    navigationManagerController?.onDestroy()
                }
                // The driver left the car with the destination already reached: the navigation
                // this session presented ends with the session (spec: `auto/navigation-view` —
                // Navigation ends when the car session ends after arrival). Ordered after the host
                // navigation teardown above, so the still-live trip collector cannot publish a
                // trip built from the state this resets; confined like every other teardown step,
                // because a fault here must not escape into the library's dispatch. Reading the
                // engine's state is the whole guard: a session that never navigated reads the
                // default, and the predicate turns that into a no-op.
                guardedHostCall("end navigation after arrival", tag = SESSION_DIAG_TAG) {
                    val endState = navigationViewModel.state.value
                    val ended = endNavigationAfterArrival(endState, navigationViewModel::stopNavigation)
                    SessionLog.navigationEndDecision(endState, ended)
                }
                sessionDestroyed = true
                guardedHostCall("stop observing", tag = SESSION_DIAG_TAG) { stopObserving() }
                // Releases a still-held surface and clears the host registration
                // (spec: car-host-fault-isolation — "Session ends with a surface held").
                guardedHostCall("end car session surface", tag = SESSION_DIAG_TAG) {
                    surfaceHost().endSession()
                }
                guardedHostCall("cancel session scope", tag = SESSION_DIAG_TAG) { scope.cancel() }
            }
        })
        startWarmup()
    }

    internal val navigationViewModel: NavigationViewModel by lazy {
        entryPoint.navigationViewModel()
    }

    /**
     * Chooses this session's vehicle and applies it (spec: `vehicle-profile` — "A car session selects the
     * vehicle the car identifies"). The store goes back through the car's own settings provider, so a
     * profile created here is the one the phone's vehicle topic lists; the chosen profile is recorded for
     * the car's preferences root, which names it and the source it was chosen by (design D9).
     *
     * The model read answers null whenever the host reports none, and [VehicleSelection] then takes the
     * surface's fallback — the AAOS device binding or the phone's one-time profile (design D6).
     */
    private suspend fun selectVehicle() {
        val provider = entryPoint.autoSettingsProvider()
        val settings = provider.load()
        // A host that has not negotiated yet answers no level, which counts as an unreadable model.
        val carApiLevel = runCatching { carContext.carAppApiLevel }.getOrDefault(0)
        val surface = carSurfaceOf(carContext)
        val result = VehicleSelection(
            carApiLevel = carApiLevel,
            log = SelectionLog { line -> DiagnosticsLog.log(SESSION_DIAG_TAG, line) }
        ).selectForCarSession(
            store = VehicleStoreCodec.decode(settings.vehicleStoreJson),
            surface = surface,
            deviceId = if (surface == CarSurface.AAOS) headUnitIdOf(carContext) else null,
            model = CarHardwareModelSource(carContext).fetchModel()
        )
        val storeJson = VehicleStoreCodec.encode(result.store)
        if (storeJson != settings.vehicleStoreJson) {
            provider.save(settings.copy(vehicleStoreJson = storeJson))
        }
        ChosenVehicleRecord.publish(
            result.vehicle?.let { ChosenVehicle(label = it.label, source = result.source) }
        )
    }

    /**
     * Process-wide car-session-presence publisher (spec: `car-session-presence`):
     * resolved lazily so a session that never starts (or fails during warmup) does
     * not construct the phone-facing seam.
     */
    private fun carSessionPresence() = entryPoint.carSessionPresence()

    /**
     * NavigationManager lifecycle (spec: auto/navigation-view — "Leave
     * navigation at any time"): registers the callback + navigationStarted()
     * on navigation start, navigationEnded() + clear on stop, so the host ETA
     * card stop button works. Null until first navigation start; [CarContext]
     * is only available after [Session.configure].
     */
    private var navigationManagerController: NavigationManagerController? = null

    private fun navigationManagerController(): NavigationManagerController =
        navigationManagerController ?: NavigationManagerController(
            carContext.getCarService(NavigationManager::class.java),
            onStop = { navigationViewModel.stopNavigation() }
        ).also { navigationManagerController = it }

    internal val entryPoint: AutoEntryPoint by lazy {
        val application = carContext.applicationContext
        EntryPointAccessors.fromApplication(
            application,
            AutoEntryPoint::class.java
        )
    }

    /** Session-scoped car surface owner (spec: car-host-fault-isolation). */
    private fun surfaceHost(): com.naviveylin.core.platform.CarSurfaceHost = entryPoint.autoSurfaceHost()

    override fun onCreateScreen(intent: Intent): Screen {
        SessionLog.onCreateScreen(
            intent,
            warmupCompleted = warmupCompleted,
            sinceSessionMs = System.currentTimeMillis() - sessionStartMs
        )
        return runCatching {
            // The root screen is always the real one (RootScreen or
            // NavigationScreen). It does not need the native client, so it can
            // be served as the very first template without waiting for warmup.
            // Never return a transient loading screen here: it would become the
            // stack root and, because ScreenManager cannot pop the root, any
            // later popToRoot() would re-reveal it and wedge the session.
            val screen = initialScreen()
            if (warmupCompleted) {
                startObserving()
                handleDeepLink(intent)
            } else {
                // Warmup still running; the deep link is processed when it
                // finishes (see onWarmupComplete).
                pendingIntent = intent
            }
            // Restore a still-active car mode (free driving) as a PUSHED screen
            // once the observer is live — never as the session root (D1). The
            // navigation case is covered by the observer's first emission.
            restoreDrivingMode()
            screen
        }.getOrElse { e ->
            SessionLog.failed("onCreateScreen", e)
            ErrorScreen(
                carContext,
                "Startup failed: ${e.message ?: "unknown error"}",
                onRetry = { retryStartup() }
            )
        }
    }

    override fun onNewIntent(intent: Intent) {
        SessionLog.onNewIntent(intent, System.currentTimeMillis() - sessionStartMs)
        runCatching {
            if (warmupCompleted) {
                handleDeepLink(intent)
            } else {
                pendingIntent = intent
            }
        }.onFailure { e ->
            SessionLog.failed("onNewIntent", e)
        }
    }

    /**
     * Background warmup: resolve the Hilt entry point and touch the native
     * client singleton off the main thread, then hand off to the real screens.
     *
     * Never lets the session wedge:
     * - exceptions are caught and surfaced as [ErrorScreen] instead of killing
     *   the process (a warmup crash previously left the host in an error/restart
     *   loop with no usable diagnostic);
     * - the whole init is time-boxed by [WARMUP_TIMEOUT_MS]. A native client
     *   build that blocks forever can not be interrupted cooperatively, so the
     *   timeout merely stops waiting and reports the last completed step — the
     *   stuck thread leaks but the session stays usable and Retryable after the
     *   host restarts the process.
     */
    internal fun startWarmup() {
        warmupJob = scope.launch(CoroutineName("warmup")) {
            SessionLog.warmupStarted()
            val result = runCatching {
                withTimeoutOrNull(WARMUP_TIMEOUT_MS) { warmupClient() }
            }
            if (sessionDestroyed) return@launch
            reportWarmupOutcome(result)
        }
    }

    /**
     * The warmup's own work, off the main thread: touch the native client singleton, the favourites store, the
     * navigation engine and the installed map databases, each step logged with the time it took.
     *
     * @return true when every step ran; the timeout wrapper answers null instead of calling this at all
     */
    private suspend fun warmupClient(): Boolean = withContext(Dispatchers.Default) {
        val start = System.currentTimeMillis()
        var lastStepAt = start
        lastWarmupStep = "Resolving Hilt entry point"
        SessionLog.warmupStep(lastWarmupStep, 0)
        entryPoint
        lastStepAt = step("Entry point resolved", lastStepAt)
        lastWarmupStep = "Building native client"
        SessionLog.warmupStep(lastWarmupStep, System.currentTimeMillis() - lastStepAt)
        lastStepAt = System.currentTimeMillis()
        entryPoint.autoClientProvider().client()
        lastWarmupStep = "Native client ready"
        SessionLog.warmupStep(lastWarmupStep, System.currentTimeMillis() - lastStepAt)

        // Init the favorites repository as soon as the client is
        // built: favorites depend only on the client (JNI + JSON
        // file), not on map databases, so they become available
        // before the (slower) map database open. Best effort —
        // failures are logged, not fatal.
        lastStepAt = System.currentTimeMillis()
        lastWarmupStep = "Initializing favorites"
        SessionLog.warmupStep(lastWarmupStep, 0)
        try {
            val favoritesFile = File(
                carContext.applicationContext.filesDir,
                // One declaration of the store's file name, shared with the favourites
                // screen's observation, which establishes the store when no warmup
                // produced its readiness (issue #995).
                FAVORITES_FILE
            ).absolutePath
            entryPoint.autoFavoritesProvider().init(favoritesFile)
        } catch (e: Exception) {
            Log.w(TAG, "favorites init failed", e)
        }
        lastWarmupStep = "Favorites ready"
        SessionLog.warmupStep(lastWarmupStep, System.currentTimeMillis() - lastStepAt)

        // Resolve the process-scoped navigation engine: a car-only
        // process must instantiate it, so "Navigate here" and
        // turn-by-turn work without the phone UI (spec:
        // `auto-cross-device-sync` — Car-only navigation start).
        lastStepAt = System.currentTimeMillis()
        lastWarmupStep = "Activating navigation engine"
        SessionLog.warmupStep(lastWarmupStep, 0)
        try {
            entryPoint.navigationViewModel()
        } catch (e: Exception) {
            Log.w(TAG, "navigation engine init failed", e)
        }
        lastWarmupStep = "Navigation engine ready"
        SessionLog.warmupStep(lastWarmupStep, System.currentTimeMillis() - lastStepAt)

        // Mirror the phone app's initMap(): open every installed
        // map database so the map renders and search/geocoding
        // find results. Best effort — failures are logged, not
        // fatal.
        lastStepAt = System.currentTimeMillis()
        lastWarmupStep = "Opening installed map databases"
        SessionLog.warmupStep(lastWarmupStep, 0)
        try {
            val filesDir = carContext.applicationContext.filesDir.absolutePath
            entryPoint.autoClientProvider().openMapDatabases(filesDir)
        } catch (e: Exception) {
            Log.w(TAG, "openMapDatabases failed", e)
        }
        lastWarmupStep = "Opening map databases done"
        SessionLog.warmupStep(lastWarmupStep, System.currentTimeMillis() - lastStepAt)

        val total = System.currentTimeMillis() - start
        SessionLog.warmupBlockDone(total)
        SessionLog.warmupDuration(total)
        true
    }

    /**
     * Report what warmup answered: the client is ready, a step failed (surfaced as [ErrorScreen]), or the
     * timeout stopped waiting and only the last completed step is known.
     */
    private fun reportWarmupOutcome(result: Result<Boolean?>) {
        val exception = result.exceptionOrNull()
        if (exception != null) {
            if (exception is CancellationException) return
            SessionLog.failed("startWarmup", exception)
            showStartupFailure(
                "Startup failed: ${exception.message ?: exception.javaClass.simpleName}"
            )
            return
        }
        if (result.getOrNull() == true) {
            warmupCompleted = true
            SessionLog.warmupComplete()
            onWarmupComplete()
            return
        }
        DiagnosticsLog.log(
            SessionLog.SESSION_TAG,
            "Warmup timed out after ${WARMUP_TIMEOUT_MS}ms (last step: $lastWarmupStep)"
        )
        showStartupFailure(
            "Map data initialization timed out after ${WARMUP_TIMEOUT_MS / 1000}s " +
                "(last step: $lastWarmupStep). Retry or restart the app."
        )
    }

    /** Log a warmup step with elapsed time since [sinceMs]; returns the new timestamp. */
    private fun step(step: String, sinceMs: Long): Long {
        val now = System.currentTimeMillis()
        lastWarmupStep = step
        SessionLog.warmupStep(step, now - sinceMs)
        return now
    }

    /** Runs on the main thread once warmup succeeded. Never throws out. */
    private fun onWarmupComplete() {
        runCatching {
            val intent = pendingIntent
            pendingIntent = null
            if (intent != null) {
                handleDeepLink(intent)
            }
            startLocation()
            startObserving()
            restoreDrivingMode()
        }.onFailure { e ->
            SessionLog.failed("onWarmupComplete", e)
            showStartupFailure("Startup failed: ${e.message ?: e.javaClass.simpleName}")
        }
    }

    /** Start the AA location source (GPS marker + follow mode on the car map). */
    private fun startLocation() {
        runCatching {
            entryPoint.autoLocationProvider().start()
            locationStarted = true
        }.onFailure { e ->
            Log.w(TAG, "location start failed", e)
        }
    }

    private fun initialScreen(): Screen {
        // The session root is ALWAYS the browse map (design D1, spec:
        // auto/navigation-view — "Leave navigation at any time"): the car-app
        // ScreenManager cannot pop the root, so a transient-mode view
        // (navigation or free driving) restored at session start must never be
        // rooted — when its mode ends, the stack could never leave it (bare
        // map + dead back "X"). Restored modes are PUSHED on top instead:
        // navigation via the observer's first state emission, free driving via
        // [restoreDrivingMode].
        return MapScreen(
            carContext,
            navigationViewModel,
            resolvedDark = resolvedDark,
            onDarkModeChanged = ::updateDarkModePreference
        )
    }

    /**
     * Read a phone → car deep link and act on it.
     *
     * The whole path runs in the session's own coroutine: a short link needs a network resolution
     * before it can be read, and that hop must never sit on the host path (guidelines/Design.md §4
     * and §8 — nothing blocking on the host thread, no native work on it either). The resolver is
     * asked only for a short link, so a `geo:` URI or a full place link is read without any I/O.
     */
    private fun handleDeepLink(intent: Intent) {
        val payload = intent.dataString ?: intent.getStringExtra(Intent.EXTRA_TEXT)
        scope.launch(CoroutineName("deep-link")) {
            dispatchDeepLink(
                readDeepLinkPayload(
                    payload = payload,
                    parseIntent = { DeepLinkParser.parse(intent) },
                    resolver = { url -> ShortLinkResolver().resolve(url) }
                )
            )
        }
    }

    /**
     * Log the outcome's shape and act on it: a coordinate navigates directly, a query is geocoded
     * through [AutoEntryPoint.autoSearchProvider] with the first match, and a map link that could
     * not be read is reported on the car screen instead of being geocoded.
     */
    private fun dispatchDeepLink(result: DeepLinkResult) {
        Log.d(TAG, deepLinkLogMessage(result))

        when (val action = deepLinkAction(result)) {
            is DeepLinkAction.Navigate -> navigationViewModel.navigateTo(action.lat, action.lon)
            is DeepLinkAction.Geocode -> geocodeDeepLink(action.query)
            DeepLinkAction.ReportUnusable -> navigationViewModel.reportError(
                carContext.stringResolver().get(R.string.deep_link_unreadable),
                SurfaceOrigin.CAR
            )
            DeepLinkAction.Nothing -> Unit
        }
    }

    private fun geocodeDeepLink(query: String) {
        scope.launch(CoroutineName("deep-link-geocode")) {
            val results = withContext(Dispatchers.Default) {
                try {
                    // No position context for a deep link: a null reference orders
                    // the candidates by match tier and quality, which is what a
                    // "best match" pick wants (spec: search-result-ranking).
                    entryPoint.autoSearchProvider().searchLocations(query, MAX_GEOCODE_RESULTS, null)
                } catch (e: Exception) {
                    Log.e(TAG, "Deep link geocoding failed", e)
                    emptyList()
                }
            }
            val first = results.firstOrNull()
            if (first != null) {
                Log.d(TAG, "Deep link geocoded '${query}' → ${first.label}")
                navigationViewModel.navigateTo(
                    first.lat,
                    first.lon,
                    origin = SurfaceOrigin.CAR
                )
            } else {
                Log.w(TAG, "Deep link geocoding found no match for '$query'")
                navigationViewModel.reportError(
                    carContext.getString(R.string.deep_link_no_match, query),
                    SurfaceOrigin.CAR
                )
            }
        }
    }

    private fun startObserving() {
        if (observeJob != null) return
        observeJob = scope.launch(CoroutineName("navigation-state")) {
            navigationViewModel.state
                .map { it.isNavigating }
                .distinctUntilChanged()
                .collect { isNavigating -> applyNavigating(isNavigating) }
        }
        // Trip metadata for the cluster / heads-up display (spec:
        // auto-navigation-hints — "Trip metadata for cluster and heads-up
        // display"). Separate collector: this one needs every state emission,
        // not just the isNavigating edges. Launched after the navigation-state
        // collector, which is what declares the app as the active navigation
        // app before any updateTrip is sent. The first emission also seeds a
        // session that was created (or restored) mid-navigation.
        tripJob = scope.launch(CoroutineName("trip")) {
            navigationViewModel.state.collect { navState ->
                if (tripSendAllowed(navState.isNavigating, hostGate.started)) publishTripMetadata(navState)
            }
        }
        // Observe failures. Only the ones that concern the car are shown: the engine's own failures
        // and failures raised for the car — never one the phone surface caused, and never the phone's
        // own failures, which the phone shows itself (spec: `navigation-engine` — Errors carry the
        // surface that caused them; its new scenario requires the phone to present the engine-wide
        // ones). The wording comes from the failure's reason, so the car names a cause the same way the
        // phone does (spec: `routing-failure-reporting` — Each reason is worded by the surface).
        errorJob = scope.launch(CoroutineName("error")) {
            navigationViewModel.state
                .map { navState ->
                    navState.failure?.takeIf { it.appliesTo(SurfaceOrigin.CAR) }
                }
                .distinctUntilChanged()
                .collect { failure -> showCarFailure(failure) }
        }
        // Observe the route calculation in flight and raise the wait notice once it has
        // outlasted the delay (spec: `route-calculation-feedback` — Car wait notice while a
        // route is being calculated). The engine publishes the calculation immediately; the
        // delay lives here, at the display site, so the phone is not made to wait for it
        // (design D5). A percent change re-runs the sync, which updates the notice in place.
        noticeJob = scope.launch(CoroutineName("calculation-notice")) {
            navigationViewModel.state
                .map { navState -> navState.calculation }
                .distinctUntilChanged()
                .collect { calculation -> onCalculationChanged(calculation) }
        }
    }

    /**
     * Apply one navigation-state edge to the host screens, deferred while the session is not started.
     *
     * Host navigation state and the screen stack are both host mutations: while the session is not
     * started they are deferred and re-applied once on the next start (spec: car-host-fault-isolation
     * — Bounded host-facing traffic while not visible).
     */
    private fun applyNavigating(isNavigating: Boolean) {
        if (!hostGate.allowHostMutation()) {
            Log.d(TAG, "session not started — navigation view sync deferred")
            return
        }
        if (isNavigating) {
            navigationManagerController().onNavigationStarted()
            showNavigationScreen()
        } else {
            navigationManagerController()?.onNavigationEnded()
            showRootScreen()
        }
    }

    /**
     * Publish one state emission's trip metadata.
     *
     * A stopped session does not withdraw this send (spec: car-host-fault-isolation — Trip metadata
     * publishing is bounded by the navigation period): the cluster and the heads-up display keep
     * showing guidance while another car app is in front.
     */
    private fun publishTripMetadata(navState: NavigationState) {
        navigationManagerController().publishTrip(navState) { state ->
            carTripFor(state, carContext.stringResolver())
        }
    }

    private fun stopObserving() {
        observeJob?.cancel()
        observeJob = null
        errorJob?.cancel()
        errorJob = null
        tripJob?.cancel()
        tripJob = null
        noticeJob?.cancel()
        noticeJob = null
        noticeArmJob?.cancel()
        noticeArmJob = null
        noticeArmToken = null
        cancelNoticeDwell()
        cancelSurfaceFailureReport()
    }

    private fun getNavigationScreen(): NavigationScreen {
        if (navigationScreen == null) {
            navigationScreen = NavigationScreen(carContext, navigationViewModel, resolvedDark = resolvedDark)
        }
        return navigationScreen!!
    }

    private fun showNavigationScreen() {
        Log.d(TAG, "Switching to NavigationScreen")
        if (screenStack.isNavigationShown) {
            // The navigation screen is already on the stack; it re-renders in
            // place from its own state collector (D4). Never push a duplicate.
            Log.d(TAG, "NavigationScreen already on stack — no re-push")
            return
        }
        if (!hostGate.allowHostMutation()) {
            Log.d(TAG, "session not started — navigation screen push deferred")
            return
        }
        SessionLog.push("NavigationScreen")
        val screen = getNavigationScreen()
        val landed = guardedHostCall("push NavigationScreen") {
            carContext.getCarService(ScreenManager::class.java).push(screen)
        }
        // Only a landed push is recorded: claiming a screen the host refused makes this
        // method early-return forever and the next state emission never re-pushes
        // (spec: car-host-fault-isolation — Host screen-stack mutations are balanced).
        screenStack.onNavigationPush(landed)
    }

    private fun showRootScreen() {
        if (!hostGate.allowHostMutation()) {
            Log.d(TAG, "session not started — root screen pop deferred")
            return
        }
        Log.d(TAG, "Switching to RootScreen")
        SessionLog.popToRoot()
        val landed = guardedHostCall("popToRoot (root screen)") {
            carContext.getCarService(ScreenManager::class.java).popToRoot()
        }
        if (landed) {
            navigationScreen = null
            // The pop took every notice with it, so the records must not claim a screen: a notice
            // this session still believed in would keep a dwell job pointing at a screen that is
            // no longer on the stack (spec: car-host-fault-isolation — Host screen-stack mutations
            // are balanced).
            calculationNotice = null
            calculationNoticeBucket = null
            calculationNoticeShownAtMs = null
            cancelNoticeDwell()
            screenStack.onRootPopped()
        }
        // A rejected pop keeps the cached screen and the record: the screen is still on
        // the stack, so forgetting it would make the next push a duplicate. The retry path
        // is the deferred host sync (a pop attempted while the session is stopped is
        // re-applied on the next start).
    }

    /**
     * Apply the state the session finds on its first started emission after a deferred
     * (backgrounded) transition (spec: car-host-fault-isolation — Bounded host-facing
     * traffic while not visible): the navigation screen and the host navigation state
     * are brought in line exactly once, so a transition that happened while stopped is
     * not lost.
     */
    private fun syncHostWithCurrentState() {
        // Each application step is confined on its own, so a fault in one of them still
        // lets the other run (spec: car-host-fault-isolation — No fault escapes into the
        // host path).
        guardedHostCall("sync host navigation state", tag = SESSION_DIAG_TAG) {
            if (navigationViewModel.state.value.isNavigating) {
                navigationManagerController().onNavigationStarted()
                showNavigationScreen()
            } else {
                navigationManagerController()?.onNavigationEnded()
                showRootScreen()
            }
        }
        // A failure raised while the session was stopped is shown once now — car failures and
        // engine-wide ones only.
        guardedHostCall("show deferred error notice", tag = SESSION_DIAG_TAG) {
            val navState = navigationViewModel.state.value
            navState.failure
                ?.takeIf { it.appliesTo(SurfaceOrigin.CAR) }
                ?.let { showError(failureNoticeText(it)) }
        }
        // A notice whose dismissal was skipped while the session was stopped is removed
        // once now that host mutations are allowed again (spec: car-host-fault-isolation —
        // "Deferred mutation after the session ended").
        val owedNotice = screenStack.consumeOwedDismissal() as? ErrorOverlayScreen
        if (owedNotice != null) {
            val removed = guardedHostCall("remove ErrorOverlayScreen (deferred)") {
                carContext.getCarService(ScreenManager::class.java).remove(owedNotice)
            }
            if (removed) {
                if (errorNotice === owedNotice) errorNotice = null
                screenStack.onErrorNoticeDismissed(owedNotice)
            }
        }
        // The wait notice belongs to the calculation in flight: re-applied once now (a push
        // deferred by the stop), and — the other way round — a notice whose calculation ended
        // while the session was stopped is removed here and never shown
        // (spec: `route-calculation-feedback` — The car notice never outlives its calculation).
        guardedHostCall("sync calculation notice", tag = SESSION_DIAG_TAG) {
            applyCalculationNotice(navigationViewModel.state.value.calculation)
        }
        val owedCalculationNotice =
            screenStack.consumeOwedCalculationDismissal() as? RouteCalculatingScreen
        if (owedCalculationNotice != null) {
            val removed = guardedHostCall("remove RouteCalculatingScreen (deferred)") {
                carContext.getCarService(ScreenManager::class.java).remove(owedCalculationNotice)
            }
            if (removed) {
                if (calculationNotice === owedCalculationNotice) calculationNotice = null
                screenStack.onCalculationNoticeDismissed(owedCalculationNotice)
            }
        }
    }

    /**
     * Restore a still-active free-driving session as a PUSHED screen (D1).
     * Called after the observer is live so the stack root (always the browse
     * map) is already in place; navigation restore needs no such helper — the
     * observer's first emission pushes the navigation screen. Gated on
     * `!isNavigating`: the free-driving and navigation modes are mutually
     * exclusive (the navigation controller clears the free-driving flag on
     * navigation start), and the gate keeps a race from stacking both views.
     *
     * At most once per session (spec: auto/free-driving — Free-driving restore is
     * idempotent): [onCreateScreen] and [onWarmupComplete] both call this, and the
     * free-driving flag survives a session destroy, so an unguarded restore pushed the
     * view twice (two renderers, plus a ghost view under the top one).
     */

    companion object {
        internal const val TAG = "NavigationSession"

        /**
         * How long a notice the session pushed stays up without a tap (spec:
         * `car-host-fault-isolation` — A pushed notice dismisses itself within a bounded time).
         * Ten seconds: long enough to read a routing failure at a junction, short enough that the
         * driver does not have to dismiss it. Also the dwell of a failed reroute's surface report
         * (spec: `route-calculation-feedback`).
         */
        internal const val ERROR_DISPLAY_MS = 10_000L

        /**
         * How long a route calculation may run before the car shows the wait notice. Provisional
         * until measured on a device (`ROUTE calc done:` entries — change
         * `show-route-calculation-progress`, task 5.3): a fast route must never flash a screen,
         * a long one must not leave the driver in silence.
         */
        internal const val CALCULATION_NOTICE_DELAY_MS = 400L
        private const val MAX_GEOCODE_RESULTS = 1

        // The favourites persistence file (same as the phone app's) is declared once for the car path in
        // FavoritesScreenObservations.kt: the warmup opens it and the favourites screen's observation
        // initialises an unready store from it, so the two cannot drift apart (issue #995).

        /**
         * Cap on cold-start warmup (Hilt entry point + native client build).
         * A healthy first init usually takes a few seconds; give slow devices
         * headroom, but never let a stuck warmup hold the first screen up indefinitely.
         */
        private const val WARMUP_TIMEOUT_MS = 45_000L
    }
}
