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
