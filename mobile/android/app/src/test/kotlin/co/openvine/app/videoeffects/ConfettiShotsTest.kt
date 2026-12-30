package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class ConfettiShotsTest {

    private fun check(ages: List<Float>, lives: List<Float>, number: Int, shown: ConfettiShots.Shown) {
        assertArrayEquals(ages.toFloatArray(), shown.ages, 1e-5f)
        assertArrayEquals(lives.toFloatArray(), shown.lives, 1e-5f)
        assertEquals(number, shown.number)
    }

    @Test
    fun firesAsTheEffectStartsAndSpreadsItsShotsEvenlyOverTheWindow() {
        // The Swift test pins the same numbers.
        val shots = ConfettiShots(emptyMap())
        check(listOf(1f, -1f), listOf(4f, 0f), 0, shots.at(1_000_000))
        check(listOf(0.85f, 4f), listOf(3.15f, 4f), 1, shots.at(4_000_000))

        val short = ConfettiShots(mapOf("durationUs" to 1_000_000L))
        check(listOf(0.9f, -1f), listOf(1f, 0f), 0, short.at(900_000))
    }

    @Test
    fun firesOnTheBeatsAndHasNothingInTheAirBeforeTheFirst() {
        val shots = ConfettiShots(mapOf("beatsUs" to listOf(3_000_000, 500_000), "durationUs" to 4_000_000L))
        check(listOf(-1f, -1f), listOf(0f, 0f), -1, shots.at(400_000))
        check(listOf(0.2f, 2.7f), listOf(1f, 3.5f), 1, shots.at(3_200_000))
    }

    @Test
    fun leavesNothingInTheAirWhereItsWindowEnds() {
        for (durationUs in listOf(1_000_000L, 3_000_000L, 5_000_000L, 6_300_000L)) {
            val shown = ConfettiShots(mapOf("durationUs" to durationUs)).at(durationUs)
            for (k in 0..1) {
                if (shown.ages[k] >= 0) assert(shown.ages[k] >= shown.lives[k] - 1e-3) { "$durationUs, shot $k" }
            }
        }
    }

    @Test
    fun drawsTheNotebookAnewEightTimesASecond() {
        assertEquals(0L, DoodleNotebookVideoEffect.strokeOf(124_999))
        assertEquals(1L, DoodleNotebookVideoEffect.strokeOf(125_000))
        assertEquals(15L, DoodleNotebookVideoEffect.strokeOf(1_999_999))
        assertEquals(0L, DoodleNotebookVideoEffect.strokeOf(2_000_000))
        assertEquals(15L, DoodleNotebookVideoEffect.strokeOf(-1))
    }
}
