package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class PoliceLightsPulsesTest {

    @Test
    fun aLightComesOnHoldsAndGoesDarkOncePerStrike() {
        assertEquals(0f, PoliceLightsPulses.lit(-1))
        assertEquals(0f, PoliceLightsPulses.lit(0))
        assertEquals(0.5f, PoliceLightsPulses.lit(25_000), 1e-6f)
        assertEquals(1f, PoliceLightsPulses.lit(50_000))
        assertEquals(1f, PoliceLightsPulses.lit(150_000))
        assertEquals(0.5f, PoliceLightsPulses.lit(275_000), 1e-6f)
        assertEquals(0f, PoliceLightsPulses.lit(400_000))
        assertEquals(0f, PoliceLightsPulses.lit(2_000_000))
    }

    @Test
    fun theStrikesTakeTurnsStartingWithTheLeftLight() {
        val strikes = longArrayOf(0, 500_000, 1_000_000)

        assertArrayEquals(floatArrayOf(1f, 0f), PoliceLightsPulses.at(strikes, 100_000), 0f)
        assertArrayEquals(floatArrayOf(0f, 1f), PoliceLightsPulses.at(strikes, 600_000), 0f)
        assertArrayEquals(floatArrayOf(1f, 0f), PoliceLightsPulses.at(strikes, 1_100_000), 0f)
        assertArrayEquals(floatArrayOf(0f, 0f), PoliceLightsPulses.at(strikes, 1_500_000), 0f)
    }

    @Test
    fun aLightKeepsGoingDarkWhileTheOtherSideComesOn() {
        // On the beat strikes may be a third of a second apart.
        val strikes = longArrayOf(0, 333_334)

        val pulse = PoliceLightsPulses.at(strikes, 358_334)

        assertEquals(PoliceLightsPulses.lit(358_334), pulse[0], 1e-6f)
        assertEquals(0.5f, pulse[1], 1e-6f)
    }

    @Test
    fun bothLightsAreDarkBeforeTheFirstStrike() {
        assertArrayEquals(
            floatArrayOf(0f, 0f),
            PoliceLightsPulses.at(longArrayOf(400_000), 300_000),
            0f,
        )
        assertArrayEquals(floatArrayOf(0f, 0f), PoliceLightsPulses.at(LongArray(0), 0), 0f)
    }
}
