package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.PI

class CubeTurnTest {

    private fun check(expected: List<Double>, actual: CubeTurn.Place) {
        assertEquals("turn", expected[0], actual.turn, 1e-6)
        assertEquals("tip", expected[1], actual.tip, 1e-6)
        assertEquals("back", expected[2], actual.back, 1e-6)
    }

    @Test
    fun movesAsTheSwiftCubeDoes() {
        // Worked out independently of both; the Swift test pins the same numbers.
        check(listOf(0.7590797, 0.2592739, 1.5399810), CubeTurn(emptyMap()).at(1_000_000))
        val left = CubeTurn(mapOf("intensity" to 1, "direction" to -1, "durationUs" to 5_000_000L))
        check(listOf(-5.2904420, -0.1907964, 2.4417731), left.at(4_000_000))
    }

    @Test
    fun fillsTheFrameAtBothEndsOfItsWindow() {
        val cube = CubeTurn(mapOf("durationUs" to 5_000_000L))

        check(listOf(0.0, 0.0, 0.0), cube.at(0))
        check(listOf(PI, -0.1806856, 1.9), cube.at(2_500_000))
        check(listOf(0.0, 0.0, 0.0), cube.at(5_000_000))
        assertEquals(0.0, cube.at(4_999_999).back, 1e-6)
    }

    @Test
    fun drawsBackLessAsItFadesAndNotAtAllWithoutIntensity() {
        val fading = CubeTurn(mapOf("durationUs" to 5_000_000L, "fadeInUs" to 5_000_000L))
        assertEquals(0.95, fading.at(2_500_000).back, 1e-6)

        assertEquals(0.0, CubeTurn(mapOf("intensity" to 0)).at(2_500_000).back, 0.0)
    }

    @Test
    fun staysWhereItIsWhenTheSoundGoesQuiet() {
        val quiet = CubeTurn(mapOf("soundLevels" to listOf(0.0, 0.0), "soundLevelStepUs" to 100_000))
        assertEquals(CubeTurn(emptyMap()).at(3_000_000), quiet.at(3_000_000))
    }
}
