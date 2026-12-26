package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class AuroraSettingsTest {

    @Test
    fun anAuroraWithoutSettingsDrawsTheCatalogDefaults() {
        val settings = AuroraSettings(mapOf("intensity" to 0.7))

        assertArrayEquals(floatArrayOf(1f, 0f), settings.hue, 1e-6f)
        assertEquals(0.45f, settings.reach)
        assertEquals(1f, settings.speed)
    }

    @Test
    fun readsTheSettingsUnderTheKeysTheDartCatalogStoresThem() {
        val settings = AuroraSettings(mapOf("hue" to 90.0, "reach" to 0.7, "speed" to 2.5))

        assertArrayEquals(floatArrayOf(0f, 1f), settings.hue, 1e-6f)
        assertEquals(0.7f, settings.reach)
        assertEquals(2.5f, settings.speed)
    }
}
