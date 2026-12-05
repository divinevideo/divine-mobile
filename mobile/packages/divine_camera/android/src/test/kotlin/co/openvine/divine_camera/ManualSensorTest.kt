package co.openvine.divine_camera

import org.junit.Test
import kotlin.test.assertEquals

/*
 * Manual exposure runs with auto exposure off, so an out-of-range value
 * reaches the sensor as is: a shutter longer than a frame drops the
 * recording's frame rate, and the focus slider must keep its far end at
 * infinity whatever the lens reports.
 */
internal class ManualSensorTest {
    @Test
    fun capsTheShutterAtOneFrameAt30Fps() {
        val exposure = clampManualExposure(
            iso = 400,
            exposureTimeNs = 100_000_000L,
            isoLower = 50,
            isoUpper = 3200,
            exposureTimeLowerNs = 10_000L,
            exposureTimeUpperNs = 400_000_000L,
        )

        assertEquals(MAX_MANUAL_EXPOSURE_TIME_NS, exposure.exposureTimeNs)
    }

    @Test
    fun keepsIsoAndShutterInsideTheSensorRanges() {
        val exposure = clampManualExposure(
            iso = 20,
            exposureTimeNs = 1_000L,
            isoLower = 50,
            isoUpper = 3200,
            exposureTimeLowerNs = 10_000L,
            exposureTimeUpperNs = 400_000_000L,
        )

        assertEquals(ManualExposure(iso = 50, exposureTimeNs = 10_000L), exposure)
    }

    @Test
    fun takesTheSensorsLongestWhenItIsShorterThanAFrame() {
        assertEquals(20_000_000L, maxManualExposureTimeNs(20_000_000L))
    }

    @Test
    fun roundsALowerBoundUpToWholeMicroseconds() {
        assertEquals(14L, microsecondsOf(13_200L, roundingUp = true))
        assertEquals(33_333L, microsecondsOf(MAX_MANUAL_EXPOSURE_TIME_NS))
    }

    @Test
    fun roundsTheIsoDartSent() {
        assertEquals(400, isoOf(399.6))
    }

    @Test
    fun mapsTheFarEndOfTheSliderToInfinity() {
        assertEquals(0f, focusDistanceFor(1f, 10f))
        assertEquals(10f, focusDistanceFor(0f, 10f))
    }

    @Test
    fun mapsAFocusDistanceBackToItsPosition() {
        assertEquals(0.75f, focusPositionFor(focusDistanceFor(0.75f, 8f), 8f))
    }

    @Test
    fun placesAFixedFocusLensAtInfinity() {
        assertEquals(1f, focusPositionFor(0f, 0f))
    }
}
