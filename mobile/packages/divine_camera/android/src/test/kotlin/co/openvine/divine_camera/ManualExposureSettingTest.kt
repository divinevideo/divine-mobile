package co.openvine.divine_camera

import org.junit.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

/*
 * A zoom past a lens threshold binds another camera with its own sensor
 * ranges. The settings page must show what that camera runs, and Dart
 * writes those values back with any other change, so the user's choice has
 * to survive that echo to come back on a lens that reaches it.
 */
internal class ManualExposureSettingTest {
    private val wide = ManualExposureRanges(
        isoLower = 50,
        isoUpper = 3200,
        exposureTimeLowerNs = 10_000L,
        exposureTimeUpperNs = 400_000_000L,
    )
    private val narrow = ManualExposureRanges(
        isoLower = 50,
        isoUpper = 800,
        exposureTimeLowerNs = 10_000L,
        exposureTimeUpperNs = 20_000_000L,
    )
    private val metered = ManualExposure(iso = 200, exposureTimeNs = 8_000_000L)

    private fun request(iso: Double?, exposureDurationUs: Long?) =
        mapOf("iso" to iso, "exposureDurationUs" to exposureDurationUs)

    @Test
    fun showsWhatANarrowerLensRunsAndRestoresTheChoiceOnTheWiderOne() {
        val setting = ManualExposureSetting()
        setting.write(request(1600.0, 33_333L), wide, metered)

        val shown = setting.shownOn(narrow)
        assertEquals(ManualExposure(iso = 800, exposureTimeNs = 20_000_000L), shown)
        assertEquals(shown, setting.appliedOn(narrow))

        // A brightness change on the narrower lens writes the shown values back.
        setting.write(manualExposureMap(shown!!), narrow, metered)

        assertEquals(
            ManualExposure(iso = 1600, exposureTimeNs = 33_333_000L),
            setting.appliedOn(wide),
        )
    }

    @Test
    fun takesANewValueSetOnTheNarrowerLens() {
        val setting = ManualExposureSetting()
        setting.write(request(1600.0, 33_333L), wide, metered)

        setting.write(request(400.0, 20_000L), narrow, metered)

        assertEquals(
            ManualExposure(iso = 400, exposureTimeNs = 20_000_000L),
            setting.appliedOn(wide),
        )
    }

    @Test
    fun keepsTheChoiceThroughALensWithoutAManualSensor() {
        val setting = ManualExposureSetting()
        setting.write(request(1600.0, 16_667L), wide, metered)
        assertNull(setting.appliedOn(null))

        setting.write(manualExposureMap(setting.shownOn(null)!!), null, metered)

        assertEquals(
            ManualExposure(iso = 1600, exposureTimeNs = 16_667_000L),
            setting.appliedOn(wide),
        )
    }

    @Test
    fun startsFromWhatTheCameraMetered() {
        val setting = ManualExposureSetting()

        setting.write(request(null, null), wide, metered)

        assertEquals(metered, setting.chosen)
    }

    @Test
    fun returnsToAutoExposureWithoutARequest() {
        val setting = ManualExposureSetting()
        setting.write(request(1600.0, 16_667L), wide, metered)

        setting.write(null, wide, metered)

        assertNull(setting.chosen)
    }

    @Test
    fun keepsAFocusPositionDartSendsBackUnchanged() {
        assertEquals(0.25f, repeatedFocusPosition(mapOf("position" to 0.25), 0.25f))
        assertNull(repeatedFocusPosition(mapOf("position" to 0.5), 0.25f))
        assertNull(repeatedFocusPosition(mapOf("position" to 0.25), null))
    }
}
