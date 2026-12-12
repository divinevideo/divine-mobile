package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class DeepFriedVideoEffectTest {

    @Test
    fun aDeepFriedEffectWithoutSettingsDrawsTheCatalogDefaults() {
        val settings = DeepFriedSettings(mapOf("intensity" to 0.7))

        assertArrayEquals(floatArrayOf(1f, 89 / 255f, 20 / 255f), settings.color, 1e-6f)
        assertEquals(1f, settings.size)
        assertEquals(1f, settings.grain)
    }

    @Test
    fun readsTheSettingsUnderTheKeysTheDartCatalogStoresThem() {
        val settings = DeepFriedSettings(
            mapOf("color" to 0xFF2080FF, "size" to 2.5, "grain" to 0.0),
        )

        assertArrayEquals(floatArrayOf(32 / 255f, 128 / 255f, 1f), settings.color, 1e-6f)
        assertEquals(2.5f, settings.size)
        assertEquals(0f, settings.grain)
    }

    @Test
    fun keepsTheBlocksAndTheGrainInTheCatalogsRange() {
        val tiny = DeepFriedSettings(mapOf("size" to 0.1, "grain" to -1))
        val huge = DeepFriedSettings(mapOf("size" to 9, "grain" to 7.5))

        assertEquals(0.5f, tiny.size)
        assertEquals(0f, tiny.grain)
        assertEquals(3f, huge.size)
        assertEquals(3f, huge.grain)
        assertEquals(1f, DeepFriedSettings(mapOf("size" to Double.NaN)).size)
    }
}
