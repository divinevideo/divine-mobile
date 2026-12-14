package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class BlackLightSettingsTest {

    @Test
    fun aBlackLightWithoutSettingsDrawsTheCatalogDefault() {
        assertEquals(1f, BlackLightSettings(mapOf("intensity" to 0.7)).glow)
    }

    @Test
    fun readsTheGlowUnderTheKeyTheDartCatalogStoresIt() {
        assertEquals(1.6f, BlackLightSettings(mapOf("glow" to 1.6)).glow)
        assertEquals(0f, BlackLightSettings(mapOf("glow" to 0)).glow)
    }

    @Test
    fun keepsTheGlowWithinTheCatalogRange() {
        assertEquals(2f, BlackLightSettings(mapOf("glow" to 5.0)).glow)
        assertEquals(0f, BlackLightSettings(mapOf("glow" to -1.0)).glow)
        assertEquals(1f, BlackLightSettings(mapOf("glow" to Double.NaN)).glow)
    }
}
