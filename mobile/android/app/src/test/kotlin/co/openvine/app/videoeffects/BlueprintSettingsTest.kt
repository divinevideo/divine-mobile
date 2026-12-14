package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class BlueprintSettingsTest {

    @Test
    fun aBlueprintWithoutSettingsDrawsTheCatalogDefaults() {
        val settings = BlueprintSettings(mapOf("intensity" to 0.7))
        assertEquals(0.5f, settings.sensitivity)
        assertEquals(1f, settings.density)
    }

    @Test
    fun readsTheSettingsUnderTheKeysTheDartCatalogStoresThem() {
        val settings = BlueprintSettings(mapOf("sensitivity" to 0.8, "density" to 1.6))
        assertEquals(0.8f, settings.sensitivity)
        assertEquals(1.6f, settings.density)
    }

    @Test
    fun keepsTheSettingsWithinTheCatalogRanges() {
        val high = BlueprintSettings(mapOf("sensitivity" to 3.0, "density" to 5))
        assertEquals(1f, high.sensitivity)
        assertEquals(2f, high.density)
        val low = BlueprintSettings(mapOf("sensitivity" to -1.0, "density" to 0.1))
        assertEquals(0f, low.sensitivity)
        assertEquals(0.5f, low.density)
        val missing = BlueprintSettings(mapOf("sensitivity" to Double.NaN, "density" to "x"))
        assertEquals(0.5f, missing.sensitivity)
        assertEquals(1f, missing.density)
    }
}
