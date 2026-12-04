package co.openvine.app.videoeffects

import kotlin.math.abs
import kotlin.math.max
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class MotionEffectsTest {

    @Test
    fun handheldSwayMovesAndRollsAsTheSwiftAndDartSwaysDo() {
        val sway = HandheldSway(6_300_000, 1.0, 1.0)

        // Worked out independently of all three; the Swift and Dart tests pin
        // the same numbers, so the tile sways as the renderers do.
        assertArrayEquals(
            doubleArrayOf(0.0015288649057218378, -0.01025036732397785, 0.019858391371625754),
            sway.at(1_234_567),
            1e-12,
        )
        assertArrayEquals(
            doubleArrayOf(0.0303, 0.02525, 0.035255650890285456),
            sway.bound,
            1e-12,
        )
        val other = HandheldSway(2_000_000, 1.5, 0.5)
        assertArrayEquals(
            doubleArrayOf(-0.014400219954924565, 0.024472138325193925, 0.010043468997558883),
            other.at(700_000),
            1e-12,
        )
    }

    @Test
    fun handheldSwayEndsEachLoopWhereItBegan() {
        for (loopUs in longArrayOf(1_500_000, 3_000_000, 6_300_000)) {
            val sway = HandheldSway(loopUs, 1.0, 1.0)
            assertArrayEquals(sway.at(0), sway.at(loopUs), 1e-12)
            assertArrayEquals(sway.at(250_000), sway.at(loopUs + 250_000), 1e-12)
            // In between it does move.
            assertTrue(abs(sway.at(loopUs / 2)[0] - sway.at(0)[0]) > 1e-4)
        }
    }

    @Test
    fun handheldSwayStaysWithinItsBoundOverTheLoop() {
        for (speed in doubleArrayOf(0.25, 1.0, 2.0)) {
            val sway = HandheldSway(4_000_000, speed, 2.0)
            val furthest = DoubleArray(3)
            for (t in 0L until 4_000_000L step 1_000) {
                val at = sway.at(t)
                for (c in 0 until 3) furthest[c] = max(furthest[c], abs(at[c]))
            }
            for (c in 0 until 3) {
                assertTrue(furthest[c] <= sway.bound[c])
                // The bound is not loose either: it is what the zoom hides.
                assertTrue(furthest[c] > 0.97 * sway.bound[c])
            }
        }
    }

    @Test
    fun handheldSwaySwaysAsFarOnAShortVideoAsOnALongOne() {
        for (loopUs in longArrayOf(1_000_000, 2_300_000, 6_300_000)) {
            for (speed in doubleArrayOf(0.25, 1.0)) {
                val sway = HandheldSway(loopUs, speed, 1.0)
                var x = 0.0
                var roll = 0.0
                for (t in 0L until loopUs step 5_000) {
                    x = max(x, abs(sway.at(t)[0]))
                    roll = max(roll, abs(sway.at(t)[2]))
                }
                assertTrue("$loopUs us at $speed", x > 0.97 * HandheldSway.REACH_X)
                assertTrue("$loopUs us at $speed", roll > 0.97 * HandheldSway.ROLL_RADIANS)
            }
        }
    }

    @Test
    fun handheldSwaySwaysAroundWhereThePictureStands() {
        val sway = HandheldSway(6_300_000, 1.0, 1.0)
        val sum = DoubleArray(3)
        for (i in 0 until 256) {
            val at = sway.at(i * 6_300_000L / 256)
            for (c in 0 until 3) sum[c] += at[c]
        }
        for (c in 0 until 3) assertEquals(0.0, sum[c] / 256, 1e-4 * sway.bound[c])
    }

    @Test
    fun handheldSwayDriftsFasterAtAHigherSpeed() {
        fun fastestStep(speed: Double): Double {
            val sway = HandheldSway(6_300_000, speed, 1.0)
            var fastest = 0.0
            for (t in 0L until 6_300_000L step 10_000) {
                fastest = max(fastest, abs(sway.at(t + 33_333)[0] - sway.at(t)[0]))
            }
            return fastest
        }

        assertTrue(fastestStep(2.0) > 1.5 * fastestStep(1.0))
        assertTrue(fastestStep(0.25) < 0.75 * fastestStep(1.0))
    }

    @Test
    fun handheldSwayRollsAsFarAsItsRollSetting() {
        val still = HandheldSway(6_300_000, 1.0, 0.0)
        val normal = HandheldSway(6_300_000, 1.0, 1.0)
        val double = HandheldSway(6_300_000, 1.0, 2.0)

        assertEquals(0.0, still.bound[2], 0.0)
        assertEquals(0.0, still.at(1_000_000)[2], 0.0)
        assertEquals(2 * normal.at(1_000_000)[2], double.at(1_000_000)[2], 1e-12)
        assertEquals(2 * normal.bound[2], double.bound[2], 1e-12)
        // Rolling further leaves where the picture moves alone.
        assertEquals(normal.at(1_000_000)[0], still.at(1_000_000)[0], 0.0)
        assertEquals(normal.bound[1], double.bound[1], 0.0)
    }

    @Test
    fun handheldSwayOfAnUnknownWindowLoopsOverTheLongestVideo() {
        val unknown = HandheldSway(0, 1.0, 1.0)
        val longest = HandheldSway(HandheldSway.DEFAULT_LOOP_US, 1.0, 1.0)

        assertArrayEquals(longest.at(1_234_567), unknown.at(1_234_567), 0.0)
        assertArrayEquals(longest.bound, unknown.bound, 0.0)
    }

    @Test
    fun speedLinesFitAWholeNumberOfLivesIntoTheLoop() {
        // 6.3 s at 0.5 s a life is 12.6 lives: 13 fit.
        assertArrayEquals(floatArrayOf(0f, 13f), SpeedLines.clock(0, 6_300_000, 1f), 0f)
        assertArrayEquals(floatArrayOf(6.5f, 13f), SpeedLines.clock(3_150_000, 6_300_000, 1f), 1e-5f)
        assertArrayEquals(floatArrayOf(0f, 13f), SpeedLines.clock(6_300_000, 6_300_000, 1f), 0f)
        assertArrayEquals(floatArrayOf(6.5f, 13f), SpeedLines.clock(9_450_000, 6_300_000, 1f), 1e-5f)
        // Twice as fast, twice as many.
        assertArrayEquals(floatArrayOf(13f, 25f), SpeedLines.clock(3_276_000, 6_300_000, 2f), 1e-5f)
    }

    @Test
    fun speedLinesLiveAtLeastOnceInEachLoop() {
        assertArrayEquals(floatArrayOf(0.5f, 1f), SpeedLines.clock(300_000, 600_000, 0.25f), 1e-6f)
    }

    @Test
    fun speedLinesOfAnUnknownWindowLoopOverTheLongestVideo() {
        assertArrayEquals(
            SpeedLines.clock(1_000_000, SpeedLines.DEFAULT_LOOP_US, 1f),
            SpeedLines.clock(1_000_000, 0, 1f),
            0f,
        )
    }

    @Test
    fun speedLinesRushInOnEachBeat() {
        val beats = longArrayOf(200_000, 900_000, 1_400_000)

        assertArrayEquals(floatArrayOf(-1f, 0f), SpeedLines.burst(null, 5_000_000), 0f)
        assertArrayEquals(floatArrayOf(-1f, 0f), SpeedLines.burst(beats, 199_999), 0f)
        assertArrayEquals(floatArrayOf(0f, 0f), SpeedLines.burst(beats, 200_000), 0f)
        assertArrayEquals(floatArrayOf(0.4f, 1f), SpeedLines.burst(beats, 1_300_000), 1e-6f)
        assertArrayEquals(floatArrayOf(7.6f, 2f), SpeedLines.burst(beats, 9_000_000), 1e-6f)
    }
}
