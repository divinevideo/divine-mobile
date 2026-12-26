package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class PixelStretchVideoEffectTest {

    @Test
    fun aPixelStretchWithoutSettingsDrawsTheCatalogDefaults() {
        val settings = PixelStretchSettings(mapOf("intensity" to 0.7))

        assertEquals(0.5f, settings.reach)
        assertEquals(1f, settings.speed)
        assertArrayEquals(floatArrayOf(0f, -1f, 1f), settings.axis, 0f)
        assertEquals(6.3f, settings.loopSeconds, 1e-6f)
    }

    @Test
    fun readsTheSettingsUnderTheKeysTheDartCatalogStoresThem() {
        val settings = PixelStretchSettings(
            mapOf("reach" to 0.3, "speed" to 0.0, "direction" to 2, "durationUs" to 2_500_000),
        )

        assertEquals(0.3f, settings.reach)
        assertEquals(0f, settings.speed)
        assertArrayEquals(PixelSortVideoEffect.axisOf(2), settings.axis, 0f)
        assertEquals(2.5f, settings.loopSeconds, 1e-6f)
    }

    @Test
    fun keepsTheReachAndTheSpeedInTheCatalogsRange() {
        val low = PixelStretchSettings(mapOf("reach" to 0.0, "speed" to -1))
        val high = PixelStretchSettings(mapOf("reach" to 1.5, "speed" to 9))

        assertEquals(0.2f, low.reach)
        assertEquals(0f, low.speed)
        assertEquals(0.8f, high.reach)
        assertEquals(2f, high.speed)
        assertEquals(0.5f, PixelStretchSettings(mapOf("reach" to Double.NaN)).reach)
    }

    @Test
    fun driftsOverTheLongestVideoWhenItsWindowIsNotKnown() {
        for (durationUs in listOf<Any>(0, -4, Double.NaN, Double.POSITIVE_INFINITY, "6s")) {
            val settings = PixelStretchSettings(mapOf("durationUs" to durationUs))

            assertEquals("$durationUs", 6.3f, settings.loopSeconds, 1e-6f)
        }
    }
}
