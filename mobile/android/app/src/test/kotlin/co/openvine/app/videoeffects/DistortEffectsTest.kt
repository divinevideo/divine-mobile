package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class DistortEffectsTest {

    @Test
    fun heatHazeRisesWithTheTimeSinceTheEffectStartedAtTheSpeedSet() {
        assertArrayEquals(floatArrayOf(0f, 0f), HeatHaze.rise(1f, 0), 0f)
        assertArrayEquals(floatArrayOf(10f, 3.75f), HeatHaze.rise(1f, 2_500_000), 1e-6f)
        assertArrayEquals(floatArrayOf(20f, 7.5f), HeatHaze.rise(2f, 2_500_000), 1e-6f)
        assertArrayEquals(floatArrayOf(0f, 0f), HeatHaze.rise(0f, 2_500_000), 0f)
    }

    @Test
    fun heatHazeKeepsItsRiseBelowTheRowsItsNoiseRepeatsAfter() {
        // 100 s rise 400 and 150 rows, the bands past one repeat.
        assertArrayEquals(floatArrayOf(144f, 150f), HeatHaze.rise(1f, 100_000_000), 1e-4f)
        // An hour in, both stay exact to well under a row.
        val rise = HeatHaze.rise(1f, 3_600_000_123L)
        assertEquals(14400.000492 % 256, rise[0].toDouble(), 1e-4)
        assertEquals(5400.0001845 % 256, rise[1].toDouble(), 1e-4)
    }

    @Test
    fun shatteredGlassBreaksIntoFewerLargerShardsAsItsSizeGrows() {
        assertEquals(14, ShatteredGlass.cracksOf(1f))
        assertEquals(28, ShatteredGlass.cracksOf(0.5f))
        assertEquals(9, ShatteredGlass.cracksOf(1.5f))
        assertEquals(7, ShatteredGlass.cracksOf(2f))
        assertEquals(7, ShatteredGlass.cracksOf(10f))
        assertEquals(28, ShatteredGlass.cracksOf(0.1f))
    }

    @Test
    fun shatteredGlassBreaksAnewOnEachBeat() {
        val beats = longArrayOf(200_000, 900_000, 1_400_000)

        assertEquals(0, ShatteredGlass.breakAt(null, 5_000_000))
        assertEquals(0, ShatteredGlass.breakAt(beats, 100_000))
        assertEquals(0, ShatteredGlass.breakAt(beats, 200_000))
        assertEquals(1, ShatteredGlass.breakAt(beats, 1_399_999))
        assertEquals(2, ShatteredGlass.breakAt(beats, 1_400_000))
        assertEquals(2, ShatteredGlass.breakAt(beats, 9_000_000))
    }
}
