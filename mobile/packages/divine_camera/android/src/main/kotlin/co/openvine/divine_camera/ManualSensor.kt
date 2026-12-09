// ABOUTME: Clamps manual ISO and shutter and maps the focus slider to Camera2
// ABOUTME: Pure functions over the camera's ranges, so they run in unit tests

package co.openvine.divine_camera

import kotlin.math.ceil
import kotlin.math.roundToInt

/** The ISO and exposure time manual exposure holds. */
internal data class ManualExposure(val iso: Int, val exposureTimeNs: Long)

/**
 * The longest exposure manual mode allows: one frame at 30 fps, the rate
 * the recorder runs at. Longer would drop frames.
 */
internal const val MAX_MANUAL_EXPOSURE_TIME_NS = 1_000_000_000L / 30

/**
 * The frame duration a manual exposure runs at. With auto exposure off the
 * request has to carry it, and the recorder runs at 30 fps.
 */
internal const val MANUAL_FRAME_DURATION_NS = 1_000_000_000L / 30

/** The longest exposure manual mode allows on a sensor reaching [sensorUpperNs]. */
internal fun maxManualExposureTimeNs(sensorUpperNs: Long): Long =
    minOf(sensorUpperNs, MAX_MANUAL_EXPOSURE_TIME_NS)

/**
 * [iso] and [exposureTimeNs] kept to the sensor's ranges, the exposure time
 * also to [MAX_MANUAL_EXPOSURE_TIME_NS].
 */
internal fun clampManualExposure(
    iso: Int,
    exposureTimeNs: Long,
    isoLower: Int,
    isoUpper: Int,
    exposureTimeLowerNs: Long,
    exposureTimeUpperNs: Long,
): ManualExposure {
    val longest = maxManualExposureTimeNs(exposureTimeUpperNs)
    val shortest = minOf(exposureTimeLowerNs, longest)
    return ManualExposure(
        iso = iso.coerceIn(isoLower, maxOf(isoLower, isoUpper)),
        exposureTimeNs = exposureTimeNs.coerceIn(shortest, longest),
    )
}

/** [nanoseconds] in whole microseconds, as Dart carries a duration. */
internal fun microsecondsOf(nanoseconds: Long, roundingUp: Boolean = false): Long =
    if (roundingUp) ceil(nanoseconds / 1000.0).toLong() else nanoseconds / 1000

/** The ISO Dart sent, rounded to the whole number Camera2 takes. */
internal fun isoOf(value: Double): Int = value.roundToInt()

/**
 * The Camera2 focus distance for a slider [position] from near (0) to far
 * (1). Camera2 counts in diopters, 0 being infinity and
 * [minimumFocusDistance] the nearest the lens reaches, so the far end is 0.
 * Many cameras report uncalibrated values; the order holds all the same.
 */
internal fun focusDistanceFor(position: Float, minimumFocusDistance: Float): Float =
    minimumFocusDistance * (1f - position.coerceIn(0f, 1f))

/**
 * The slider position from near (0) to far (1) for a Camera2 focus
 * [distance]; the inverse of [focusDistanceFor]. A lens with no focus range
 * sits at infinity.
 */
internal fun focusPositionFor(distance: Float, minimumFocusDistance: Float): Float {
    if (minimumFocusDistance <= 0f) return 1f
    return (1f - distance / minimumFocusDistance).coerceIn(0f, 1f)
}

/** The ISO and exposure time ranges of a camera with a manual sensor. */
internal data class ManualExposureRanges(
    val isoLower: Int,
    val isoUpper: Int,
    val exposureTimeLowerNs: Long,
    val exposureTimeUpperNs: Long,
) {
    /** The shortest exposure in whole microseconds, rounded up to stay inside. */
    val shortestUs: Long
        get() = microsecondsOf(exposureTimeLowerNs, roundingUp = true)

    /** The longest exposure manual mode allows, in whole microseconds. */
    val longestUs: Long
        get() = microsecondsOf(maxManualExposureTimeNs(exposureTimeUpperNs))

    /** [exposure] kept to these ranges; see [clampManualExposure]. */
    fun clamp(exposure: ManualExposure): ManualExposure = clampManualExposure(
        iso = exposure.iso,
        exposureTimeNs = exposure.exposureTimeNs,
        isoLower = isoLower,
        isoUpper = isoUpper,
        exposureTimeLowerNs = exposureTimeLowerNs,
        exposureTimeUpperNs = exposureTimeUpperNs,
    )
}

/**
 * The manual exposure the user chose, kept across lens changes. Each camera
 * runs it within its own ranges and Dart is shown what the bound camera
 * runs, so a lens that reaches the chosen values runs them again.
 */
internal class ManualExposureSetting {
    /** The exposure the user chose, or null for auto exposure. */
    var chosen: ManualExposure? = null
        private set

    /**
     * What a camera with [ranges] runs, or null for auto exposure. Null
     * [ranges] is a camera without a manual sensor.
     */
    fun appliedOn(ranges: ManualExposureRanges?): ManualExposure? =
        chosen?.let { ranges?.clamp(it) }

    /**
     * What Dart is shown on a camera with [ranges]: what it runs, or the
     * choice on a camera that runs auto exposure.
     */
    fun shownOn(ranges: ManualExposureRanges?): ManualExposure? = appliedOn(ranges) ?: chosen

    /**
     * Takes [request] from Dart on a camera with [ranges], its missing values
     * from [metered]; a null [request] returns to auto exposure. Dart writes
     * every picture setting back with each change, so a request that repeats
     * what it was shown keeps the choice.
     */
    fun write(request: Map<String, Any?>?, ranges: ManualExposureRanges?, metered: ManualExposure) {
        val shown = shownOn(ranges)
        if (request != null && shown != null && repeats(request, shown)) return
        chosen = request?.let {
            ranges?.clamp(
                ManualExposure(
                    iso = (it["iso"] as? Number)?.let { iso -> isoOf(iso.toDouble()) }
                        ?: metered.iso,
                    exposureTimeNs = (it["exposureDurationUs"] as? Number)?.let { us ->
                        us.toLong() * 1000
                    } ?: metered.exposureTimeNs,
                )
            )
        }
    }

    /** Returns to auto exposure. */
    fun clear() {
        chosen = null
    }

    private fun repeats(request: Map<String, Any?>, shown: ManualExposure): Boolean =
        (request["iso"] as? Number)?.let { isoOf(it.toDouble()) } == shown.iso &&
            (request["exposureDurationUs"] as? Number)?.toLong() ==
            microsecondsOf(shown.exposureTimeNs)
}

/** [exposure] as Dart carries it: the ISO and whole microseconds. */
internal fun manualExposureMap(exposure: ManualExposure): Map<String, Any> = mapOf(
    "iso" to exposure.iso.toDouble(),
    "exposureDurationUs" to microsecondsOf(exposure.exposureTimeNs),
)

/**
 * [chosen] when Dart's manual focus [request] repeats it, else null. Dart
 * writes the position back with every other change, so a lens that cannot
 * hold a distance keeps it for a lens that can.
 */
internal fun repeatedFocusPosition(request: Map<String, Any?>, chosen: Float?): Float? =
    chosen?.takeIf { (request["position"] as? Number)?.toFloat() == it }
