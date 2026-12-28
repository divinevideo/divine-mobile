package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class BurningMotionVideoEffectTest {

    @Test
    fun catchesLessMovementTheMoreSensitiveItIs() {
        // The Swift test pins the same numbers.
        assertEquals(1.2f, BurningMotionVideoEffect.spreadOf(0f), 1e-6f)
        assertEquals(0.6f, BurningMotionVideoEffect.spreadOf(0.5f), 1e-6f)
        assertEquals(0.2f, BurningMotionVideoEffect.spreadOf(1f), 1e-6f)
    }

    @Test
    fun aMissingEarlierFrameIsTheCurrentOneOrTheNextNewerOne() {
        fun bound(repeatsNewer: Boolean, vararg history: Int?) =
            EarlierFramesShaderEffect.boundHistory(history.toList(), 3, 9, repeatsNewer)

        assertEquals(listOf(1, 9, 9), bound(false, 1, null))
        assertEquals(listOf(1, 1, 1), bound(true, 1, null))
        assertEquals(listOf(1, 2, 2), bound(true, 1, 2, null))
        assertEquals("none yet", listOf(9, 9, 9), bound(true))
        assertEquals(listOf(1, 2, 3), bound(true, 1, 2, 3))
    }
}
