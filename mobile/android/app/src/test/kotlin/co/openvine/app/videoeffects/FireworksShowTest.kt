package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FireworksShowTest {

    @Test
    fun allThroughRocketsNeverBurstMoreThanThreeTimesASecond() {
        for (speed in doubleArrayOf(0.25, 0.5, 1.0, 1.6, 2.0, 3.0, 4.0)) {
            for (k in 0 until 200) {
                val spacing = FireworksShow.burstTime(k + 1, speed) - FireworksShow.burstTime(k, speed)
                assertTrue("speed $speed, burst $k: $spacing s", spacing >= 0.38 - 1e-9)
            }
        }
    }

    @Test
    fun aBurstShowsHowLongAgoItBurstAtItsSpeed() {
        val burst = FireworksShow.burstTime(3, 2.0)

        val slots = FireworksShow.at(burst + 0.25, 2.0, null)

        val slot = (0 until FireworksShow.SLOTS).first { slots[2 * it + 1] == 3f }
        assertEquals(0.5f, slots[2 * slot], 1e-5f)
    }

    @Test
    fun theFirstRocketRisesAloneAndTheOtherSlotsStayEmpty() {
        val slots = FireworksShow.at(0.0, 1.0, null)

        // The first burst lands 0.448 s in, so its rocket is already rising.
        assertEquals(-0.448f, slots[0], 1e-5f)
        assertEquals(0f, slots[1])
        for (slot in 1 until FireworksShow.SLOTS) {
            assertEquals(FireworksShow.UNUSED, slots[2 * slot])
        }
    }

    @Test
    fun onTheBeatRocketsBurstOnEachBeatTheYoungestFirst() {
        val beats = longArrayOf(0, 500_000, 1_000_000)

        val slots = FireworksShow.at(1.2, 0.5, beats)

        // Slower than real time on the beat would leave too many showing at once.
        assertArrayEquals(
            floatArrayOf(0.2f, 2f, 0.7f, 1f, 1.2f, 0f),
            slots.copyOfRange(0, 6),
            1e-5f,
        )
        assertEquals(FireworksShow.UNUSED, slots[6])
    }

    @Test
    fun onTheBeatABurstRunsFasterAtAHigherSpeed() {
        val beats = longArrayOf(0, 500_000, 1_000_000)

        val slots = FireworksShow.at(1.2, 2.0, beats)

        // The first beat's burst is 2.4 s of its own old, past its life.
        assertArrayEquals(floatArrayOf(0.4f, 2f, 1.4f, 1f), slots.copyOfRange(0, 4), 1e-5f)
        assertEquals(FireworksShow.UNUSED, slots[4])
    }

    @Test
    fun noMoreBurstsShowThanTheShaderHasSlotsFor() {
        val beats = LongArray(30) { it * 100_000L }

        val slots = FireworksShow.at(1.55, 1.0, beats)

        // Beats 0 to 22 show: the eight youngest, still rising, take the slots.
        for (slot in 0 until FireworksShow.SLOTS) {
            assertEquals(22f - slot, slots[2 * slot + 1])
        }
    }
}
