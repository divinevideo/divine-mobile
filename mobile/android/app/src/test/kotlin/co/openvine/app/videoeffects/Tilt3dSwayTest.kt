package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.abs

class Tilt3dSwayTest {

    @Test
    fun tiltsAsTheSwiftSwayDoes() {
        // Worked out independently of both; the Swift test pins the same numbers.
        assertArrayEquals(
            floatArrayOf(0.27925268f, 0.06071362f),
            Tilt3dSway(emptyMap()).at(800_000, 1f),
            1e-6f,
        )
        assertArrayEquals(
            floatArrayOf(-0.20572976f, -0.02278191f),
            Tilt3dSway(mapOf("angle" to 24, "speed" to 1.7, "durationUs" to 5_000_000L)).at(1_300_000, 0.5f),
            1e-6f,
        )
    }

    @Test
    fun endsItsWindowAsItBeganSoALoopDoesNotJump() {
        for (durationUs in listOf(700_000L, 2_300_000L, 6_300_000L)) {
            for (speed in listOf(0.2, 1.0, 2.9)) {
                val sway = Tilt3dSway(mapOf("speed" to speed, "durationUs" to durationUs))

                assertArrayEquals("$durationUs at $speed", sway.at(0, 1f), sway.at(durationUs, 1f), 1e-5f)
                // It does move in between.
                assertTrue(abs(sway.at(durationUs / 7, 1f)[0] - sway.at(0, 1f)[0]) > 0.01f)
            }
        }
    }

    @Test
    fun leansToOneSideAndHoldsStillAtNoSpeed() {
        val sway = Tilt3dSway(mapOf("angle" to 10, "speed" to 0))

        assertEquals((10 * PI / 180).toFloat(), sway.at(0, 1f)[0], 1e-6f)
        assertArrayEquals(sway.at(0, 1f), sway.at(2_500_000, 1f), 0f)
    }
}
