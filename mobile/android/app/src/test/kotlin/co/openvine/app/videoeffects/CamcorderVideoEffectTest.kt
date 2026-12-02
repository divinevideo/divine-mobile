package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CamcorderVideoEffectTest {

    private fun slots(vararg glyphs: Int) =
        FloatArray(CamcorderVideoEffect.SLOTS) { if (it < glyphs.size) glyphs[it].toFloat() else -1f }

    @Test
    fun theRecDotIsLitForHalfASecondAndThenOffForHalfASecond() {
        assertTrue(CamcorderVideoEffect.isLit(0))
        assertTrue(CamcorderVideoEffect.isLit(499_999))
        assertFalse(CamcorderVideoEffect.isLit(500_000))
        assertFalse(CamcorderVideoEffect.isLit(999_999))
        assertTrue(CamcorderVideoEffect.isLit(1_000_000))
        // Before the effect starts, as a seek can ask, it is lit.
        assertTrue(CamcorderVideoEffect.isLit(-300_000))
    }

    @Test
    fun theGrainStepsThroughItsPatterns24TimesASecond() {
        assertEquals(0f, CamcorderVideoEffect.noiseFrameOf(41_666))
        assertEquals(1f, CamcorderVideoEffect.noiseFrameOf(41_667))
        assertEquals(0f, CamcorderVideoEffect.noiseFrameOf(2_666_667))
    }

    @Test
    fun readsTheDateStampGlyphsIntoTheShadersSlots() {
        // 02.12.2026, as the Dart editor writes it.
        val stamp = listOf(0, 2, 10, 1, 2, 10, 2, 0, 2, 6)

        assertArrayEquals(
            slots(0, 2, 10, 1, 2, 10, 2, 0, 2, 6),
            CamcorderVideoEffect.stampOf(mapOf("stamp" to stamp)),
            0f,
        )
    }

    @Test
    fun leavesOutAStampItCannotDrawWhole() {
        val none = slots()

        assertArrayEquals(none, CamcorderVideoEffect.stampOf(emptyMap()), 0f)
        assertArrayEquals(none, CamcorderVideoEffect.stampOf(mapOf("stamp" to listOf(1, 16))), 0f)
        assertArrayEquals(none, CamcorderVideoEffect.stampOf(mapOf("stamp" to listOf(1, -1))), 0f)
        assertArrayEquals(none, CamcorderVideoEffect.stampOf(mapOf("stamp" to List(13) { 1 })), 0f)
        assertArrayEquals(none, CamcorderVideoEffect.stampOf(mapOf("stamp" to "02.12.2026")), 0f)
    }
}
