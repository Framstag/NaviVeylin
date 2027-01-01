package com.naviveylin.auto.host

import android.content.Context
import android.content.pm.PackageManager
import android.provider.Settings
import androidx.car.app.CarContext
import androidx.car.app.annotations.RequiresCarApi
import androidx.car.app.hardware.CarHardwareManager
import androidx.car.app.hardware.common.OnCarDataAvailableListener
import androidx.car.app.hardware.info.Model
import androidx.core.content.ContextCompat
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.vehicle.CarModelIdentity
import com.naviveylin.core.vehicle.CarModelSource
import com.naviveylin.core.vehicle.CarSurface
import com.naviveylin.core.vehicle.VehicleSelection
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * What this car host says about itself, which is all a car session may match a stored vehicle profile
 * against (spec: `vehicle-profile` — "A car session selects the vehicle the car identifies"; design D6/D8).
 *
 * The model comes from `CarInfo.fetchModel()`, the only car identity the Car App Library gives an app:
 * `HostInfo` names the host app, which is the same for every car. The read is asynchronous on the
 * library's own executor and its answer is applied on the main dispatcher by the caller, so no host call
 * blocks a host thread (design D8, `guidelines/DesignCrossVariant.md` §8a-c).
 */
internal class CarHardwareModelSource(private val carContext: CarContext) : CarModelSource {

    /**
     * The host's model identity, or null when it reports none — a host below car API level 3, a query that
     * fails, and a model whose every field is blank are the same answer: no readable model, so the
     * session's fallback for its surface applies (design D6).
     */
    override suspend fun fetchModel(): CarModelIdentity? {
        val apiLevel = runCatching { carContext.carAppApiLevel }.getOrNull()
        if (apiLevel == null || apiLevel < VehicleSelection.MIN_MODEL_API_LEVEL) {
            return report(
                identity = null,
                why = "car API level $apiLevel below ${VehicleSelection.MIN_MODEL_API_LEVEL}"
            )
        }
        return try {
            report(identity = readModel(), why = null)
        } catch (t: Throwable) {
            // A dead or refusing host surfaces as HostException/IllegalStateException out of the service
            // lookup or the fetch; the answer is no model, never a fault escaping into the session.
            report(identity = null, why = "fetch failed: $t")
        }
    }

    /** `CarInfo.fetchModel()` awaited on the library's executor; car app API level 3 and up only. */
    @RequiresCarApi(VehicleSelection.MIN_MODEL_API_LEVEL)
    private suspend fun readModel(): CarModelIdentity? =
        suspendCancellableCoroutine { continuation ->
            val carInfo = carContext.getCarService(CarHardwareManager::class.java).carInfo
            carInfo.fetchModel(
                ContextCompat.getMainExecutor(carContext),
                object : OnCarDataAvailableListener<Model> {
                    override fun onCarDataAvailable(model: Model) {
                        if (continuation.isActive) continuation.resume(model.toIdentity())
                    }
                }
            )
        }

    /** One measurement line per session: whether the host named a model, and why it named none. */
    private fun report(identity: CarModelIdentity?, why: String?): CarModelIdentity? {
        DiagnosticsLog.log(
            SESSION_DIAG_TAG,
            if (identity != null) {
                "car model readable manufacturer=${identity.manufacturer} name=${identity.name} " +
                    "year=${identity.year}"
            } else {
                "car model unreadable: ${why ?: "no manufacturer and no name"}"
            }
        )
        return identity
    }
}

/**
 * The triple is the match key, read whole, as the host words it; [CarModelIdentity.isReadable] decides
 * emptiness. Each field arrives as a `CarValue` whose payload is what the car named, if anything.
 */
private fun Model.toIdentity(): CarModelIdentity = CarModelIdentity(
    manufacturer = manufacturer.value.orEmpty(),
    name = name.value.orEmpty(),
    year = year.value?.toString().orEmpty()
)

/**
 * The surface this session runs on: the head unit itself under Android Automotive OS, a projection from
 * the phone everywhere else (design D7). The flavors are one build per distribution, so the device's own
 * automotive feature is what tells the two apart at runtime.
 */
internal fun carSurfaceOf(context: Context): CarSurface =
    if (context.packageManager.hasSystemFeature(PackageManager.FEATURE_AUTOMOTIVE)) {
        CarSurface.AAOS
    } else {
        CarSurface.PROJECTION
    }

/**
 * The head unit's `ANDROID_ID`, the binding key that makes an AAOS session select the profile this head
 * unit was bound to (design D6/D7). Null when the platform names none: the session then still creates its
 * fallback profile, but has no key to remember it by.
 */
internal fun headUnitIdOf(context: Context): String? =
    runCatching { Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID) }
        .getOrNull()
        ?.takeIf { it.isNotBlank() }
