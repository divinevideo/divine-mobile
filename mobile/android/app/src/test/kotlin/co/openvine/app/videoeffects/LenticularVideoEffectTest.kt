package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class LenticularVideoEffectTest {

    @Test
    fun tiltsAsTheSwiftCardDoes() {
        // Worked out independently of both; the Swift test pins the same numbers.
        val card = LenticularTilt(emptyMap())
        assertEquals(-1f, card.at(0), 1e-6f)
        assertEquals(0f, card.at(600_000), 1e-6f)
        assertEquals(1f, card.at(1_200_000), 1e-6f)
        assertEquals(
            -0.9685832f,
            LenticularTilt(mapOf("speed" to 1.7, "durationUs" to 5_000_000L)).at(1_300_000),
            1e-6f,
        )
    }

    @Test
    fun endsItsWindowAsItBeganSoALoopDoesNotJump() {
        for (durationUs in listOf(700_000L, 2_300_000L, 6_300_000L)) {
            for (speed in listOf(0.2, 1.0, 2.9)) {
                val card = LenticularTilt(mapOf("speed" to speed, "durationUs" to durationUs))

                assertEquals("$durationUs at $speed", -1f, card.at(0), 1e-6f)
                assertEquals("$durationUs at $speed", -1f, card.at(durationUs), 1e-6f)
            }
        }
    }

    @Test
    fun holdsHalfwayAtNoSpeed() {
        val still = LenticularTilt(mapOf("speed" to 0))

        assertEquals(0f, still.at(0), 0f)
        assertEquals(0f, still.at(1_300_000), 0f)
    }
}
