package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class CctvVideoEffectTest {

    private val empty = CctvVideoEffect.EMPTY

    private val space = CctvVideoEffect.SPACE

    private fun slots(vararg glyphs: Float) =
        FloatArray(CctvVideoEffect.SLOTS) { if (it < glyphs.size) glyphs[it] else empty }

    // 2026-12-11, as the Dart editor writes it.
    private val day = intArrayOf(2, 0, 2, 6, 12, 1, 2, 12, 1, 1)

    @Test
    fun writesTheDayThenTheClockAsItRuns() {
        // 23:59:58, 1.5 s in: the clock has moved on by one whole second.
        assertArrayEquals(
            slots(2f, 0f, 2f, 6f, 12f, 1f, 2f, 12f, 1f, 1f, space, 2f, 3f, 18f, 5f, 9f, 18f, 5f, 9f),
            CctvVideoEffect.lineOf(day, 86_398L, 1_500_000L),
            0f,
        )
    }

    @Test
    fun theClockCarriesOnPastMidnight() {
        assertArrayEquals(
            slots(0f, 0f, 18f, 0f, 0f, 18f, 0f, 1f),
            CctvVideoEffect.lineOf(IntArray(0), 86_399L, 2_000_000L),
            0f,
        )
    }

    @Test
    fun beforeTheEffectStartsTheClockShowsItsStart() {
        assertArrayEquals(
            slots(0f, 9f, 18f, 0f, 5f, 18f, 0f, 3f),
            CctvVideoEffect.lineOf(IntArray(0), 9L * 3600L + 5L * 60L + 3L, -400_000L),
            0f,
        )
    }

    @Test
    fun withoutATimeThereIsNoTimestamp() {
        assertArrayEquals(slots(), CctvVideoEffect.lineOf(day, null, 0L), 0f)
    }

    @Test
    fun readsTheTimeOfDay() {
        assertEquals(3_600L, CctvVideoEffect.timeOf(mapOf("time" to 3_600)))
        assertNull(CctvVideoEffect.timeOf(emptyMap()))
        assertNull(CctvVideoEffect.timeOf(mapOf("time" to -1)))
        assertNull(CctvVideoEffect.timeOf(mapOf("time" to 86_400)))
    }

    @Test
    fun leavesOutADayItCannotDrawWhole() {
        assertArrayEquals(day, CctvVideoEffect.dateOf(mapOf("stamp" to day.toList())))
        assertArrayEquals(IntArray(0), CctvVideoEffect.dateOf(emptyMap()))
        assertArrayEquals(IntArray(0), CctvVideoEffect.dateOf(mapOf("stamp" to listOf(1, 19))))
        assertArrayEquals(IntArray(0), CctvVideoEffect.dateOf(mapOf("stamp" to List(12) { 1 })))
        assertArrayEquals(IntArray(0), CctvVideoEffect.dateOf(mapOf("stamp" to "2026-12-11")))
    }
}
