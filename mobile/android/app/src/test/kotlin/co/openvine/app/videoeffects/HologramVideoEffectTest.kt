package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class HologramVideoEffectTest {

    private val loop = 6_300_000L

    @Test
    fun theScanlinesDriftAWholeNumberOfTimesOverTheLoop() {
        // 6.3 s at two a second: the nearest whole number is 13.
        assertEquals(0f, Hologram.clock(0, loop, 1.0)[0], 1e-6f)
        assertEquals(0.5f, Hologram.clock(loop / 26, loop, 1.0)[0], 1e-5f)
    }

    @Test
    fun theBandRollsDownFromAboveTheTopToBelowTheBottom() {
        // Two passes fit into 6.3 s, so a quarter of the way is halfway down.
        assertEquals(1.15f, Hologram.clock(0, loop, 1.0)[1], 1e-6f)
        assertEquals(0.5f, Hologram.clock(loop / 4, loop, 1.0)[1], 1e-5f)
        assertEquals(1.15f, Hologram.clock(loop / 2, loop, 1.0)[1], 1e-5f)
        assertEquals(1f, Hologram.clock(0, loop, 1.0)[2], 0f)
    }

    @Test
    fun endsWhereItBeganSoAWholeVideoLoopsWithoutAJump() {
        for (at in listOf(0L, 200_000L, 1_800_000L)) {
            assertArrayEquals(
                Hologram.clock(at, loop, 1.0),
                Hologram.clock(at + loop, loop, 1.0),
                1e-5f,
            )
        }
    }

    @Test
    fun flickersInSomeSlotsDimmingAndJumpingTheBeam() {
        // Twelve slots of 525 ms; a flicker starts 35 % into its slot.
        val first = Hologram.clock(200_000, loop, 1.0)
        assertEquals(1f - 0.015f * 0.9f, first[3], 1e-6f)
        assertEquals(0.003f * 0.9f, first[4], 1e-6f)
        assertEquals(0.12f * 0.9f, first[5], 1e-6f)
        assertEquals(0f, first[6], 0f)

        val none = Hologram.clock(525_000 + 200_000, loop, 1.0)
        assertEquals(1f, none[3], 0f)
        assertEquals(0f, none[4], 0f)
        assertEquals(0f, none[5], 0f)

        val other = Hologram.clock(3 * 525_000 + 200_000, loop, 1.0)
        assertEquals(-0.003f * 0.6f, other[4], 1e-6f)
        assertEquals(0.854f, other[6], 1e-5f)

        // Before it starts and once it is over, the beam is steady.
        assertEquals(1f, Hologram.clock(180_000, loop, 1.0)[3], 0f)
        assertEquals(1f, Hologram.clock(290_000, loop, 1.0)[3], 0f)
    }

    @Test
    fun holdsStillWithoutFlicker() {
        for (at in listOf(0L, 200_000L, 1_000_000L, 3_000_000L)) {
            val clock = Hologram.clock(at, loop, 0.0)
            assertEquals(0f, clock[2], 0f)
            assertEquals(1f, clock[3], 0f)
            assertEquals(0f, clock[4], 0f)
            assertEquals(0f, clock[5], 0f)
        }
    }

    @Test
    fun neverFlickersInAWindowShorterThanASlot() {
        for (at in 0L until 400_000L step 1_000L) {
            assertEquals(1f, Hologram.clock(at, 400_000L, 2.0)[3], 0f)
        }
    }

    @Test
    fun flickersAtMostTwiceASecondAndDimsTheBeamByAtMostThreePercent() {
        for (window in listOf(500_000L, 999_000L, 2_000_000L, 4_700_000L, 6_300_000L)) {
            val starts = mutableListOf<Long>()
            var flickering = false
            // Three loops, so the gap across the loop's seam is checked too.
            for (at in 0L until 3 * window step 1_000L) {
                val clock = Hologram.clock(at, window, 2.0)
                assertTrue("$window at $at", clock[3] >= 0.97f)
                val now = clock[3] < 1f
                if (now && !flickering) starts.add(at)
                flickering = now
            }
            for (k in 1 until starts.size) {
                assertTrue(
                    "$window: ${starts[k - 1]} to ${starts[k]}",
                    starts[k] - starts[k - 1] >= 499_000L,
                )
            }
        }
    }
}
