package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class FirelightSettingsTest {

    @Test
    fun aFirelightWithoutSettingsDrawsTheCatalogDefaults() {
        val settings = FirelightSettings(mapOf("intensity" to 0.7))

        assertArrayEquals(floatArrayOf(1f, 138f / 255f, 46f / 255f), settings.color, 1e-6f)
        assertEquals(0.35f, settings.center)
        assertEquals(0.55f, settings.reach)
        assertEquals(1f, settings.flicker)
        assertEquals(1f, settings.speed)
        assertEquals(0f, settings.loopSeconds)
    }

    @Test
    fun readsTheSettingsUnderTheKeysTheDartCatalogStoresThem() {
        val settings = FirelightSettings(
            mapOf(
                "color" to 0xFF3366FF,
                "centerX" to 0.8,
                "reach" to 0.9,
                "flicker" to 1.5,
                "speed" to 2.5,
                "durationUs" to 6_300_000,
            ),
        )

        assertArrayEquals(floatArrayOf(0.2f, 0.4f, 1f), settings.color, 1e-6f)
        assertEquals(0.8f, settings.center)
        assertEquals(0.9f, settings.reach)
        assertEquals(1.5f, settings.flicker)
        assertEquals(2.5f, settings.speed)
        assertEquals(6.3f, settings.loopSeconds, 1e-6f)
    }

    @Test
    fun keepsEachSettingWithinTheCatalogsRange() {
        val settings = FirelightSettings(
            mapOf("centerX" to 1.5, "reach" to 0.1, "flicker" to 5.0, "speed" to -1.0),
        )

        assertEquals(1f, settings.center)
        assertEquals(0.25f, settings.reach)
        assertEquals(2f, settings.flicker)
        assertEquals(0f, settings.speed)
    }
}
