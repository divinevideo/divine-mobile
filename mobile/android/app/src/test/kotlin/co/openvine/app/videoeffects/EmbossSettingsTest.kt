package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class EmbossSettingsTest {

    @Test
    fun anEmbossWithoutSettingsDrawsTheCatalogDefault() {
        assertEquals(1f, EmbossSettings(mapOf("intensity" to 0.7)).depth)
    }

    @Test
    fun readsTheDepthUnderTheKeyTheDartCatalogStoresIt() {
        assertEquals(1.6f, EmbossSettings(mapOf("depth" to 1.6)).depth)
        assertEquals(0f, EmbossSettings(mapOf("depth" to 0)).depth)
    }

    @Test
    fun keepsTheDepthWithinTheCatalogRange() {
        assertEquals(2f, EmbossSettings(mapOf("depth" to 5.0)).depth)
        assertEquals(0f, EmbossSettings(mapOf("depth" to -1.0)).depth)
        assertEquals(1f, EmbossSettings(mapOf("depth" to Double.NaN)).depth)
    }
}
