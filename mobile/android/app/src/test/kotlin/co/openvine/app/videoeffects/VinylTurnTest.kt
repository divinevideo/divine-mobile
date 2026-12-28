package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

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

    @Test
    fun doesNotJumpWhenAFadePassesTheMidpoint() {
        val cases = listOf(
            mapOf("durationUs" to 4_000_000L, "fadeInUs" to 3_000_000L),
            mapOf("durationUs" to 4_000_000L, "fadeInUs" to 4_000_000L),
            mapOf("durationUs" to 4_000_000L, "fadeOutUs" to 3_000_000L),
            mapOf("durationUs" to 4_000_000L, "fadeOutUs" to 4_000_000L),
            mapOf("durationUs" to 4_000_000L, "fadeInUs" to 3_000_000L, "fadeOutUs" to 2_000_000L),
        )
        for (params in cases) {
            val turn = VinylTurn(params)
            val fade = EffectFade.of(params)
            val durationUs = params["durationUs"] as Long
            var previous: Double? = null
            for (frame in 0..120) {
                val timeUs = durationUs * frame / 120
                val formed = fade.at(timeUs).toDouble()
                val ready = formed * formed * (3.0 - 2.0 * formed)
                val angle = turn.at(timeUs).toDouble() * ready
                if (previous != null) {
                    val delta = abs(atan2(sin(angle - previous), cos(angle - previous)))
                    assertTrue(
                        "$params jumped ${Math.toDegrees(delta)} deg at frame $frame",
                        delta < 0.25,
                    )
                }
                previous = angle
            }
        }
    }
}
