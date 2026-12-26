package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.PI
import kotlin.math.cos

class VinylTurnTest {

    @Test
    fun turnsAsTheSwiftRecordDoes() {
        // Worked out independently of both; the Swift test pins the same numbers.
        assertEquals(-1.5707964f, VinylTurn(emptyMap()).at(1_000_000), 1e-5f)
        val fast = VinylTurn(mapOf("speed" to 1.7, "durationUs" to 5_000_000L))
        assertEquals(-3.2672563f, fast.at(1_300_000), 1e-5f)
        // It winds back to level towards the end of its window.
        assertEquals(2.5132742f, fast.at(4_000_000), 1e-5f)
    }

    @Test
    fun endsItsWindowAsItBeganSoALoopDoesNotJump() {
        for (durationUs in listOf(700_000L, 2_300_000L, 6_300_000L)) {
            for (speed in listOf(0.2, 1.0, 2.9)) {
                val turn = VinylTurn(mapOf("speed" to speed, "durationUs" to durationUs))

                assertEquals("$durationUs at $speed", 0f, turn.at(0), 0f)
                assertEquals("$durationUs at $speed", 0f, turn.at(durationUs), 0f)
                // The two ways of counting meet halfway, a whole or a half turn round.
                val before = cos(turn.at(durationUs / 2 - 1).toDouble())
                assertEquals("$durationUs at $speed", before, cos(turn.at(durationUs / 2).toDouble()), 1e-3)
            }
        }
    }

    @Test
    fun turnsAtLeastOnceAndHoldsStillAtNoSpeed() {
        val slow = VinylTurn(mapOf("speed" to 0.1, "durationUs" to 1_000_000L))
        assertEquals((-PI / 2).toFloat(), slow.at(250_000), 1e-5f)

        assertEquals(0f, VinylTurn(mapOf("speed" to 0)).at(1_300_000), 0f)
    }
}
