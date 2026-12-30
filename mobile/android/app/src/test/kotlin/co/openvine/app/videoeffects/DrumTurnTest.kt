package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.PI

class DrumTurnTest {

    @Test
    fun turnsAsTheSwiftDrumDoes() {
        // Worked out independently of both; the Swift test pins the same numbers.
        assertEquals(-0.9973310, DrumTurn(emptyMap()).at(1_000_000), 1e-6)
        val left = DrumTurn(mapOf("speed" to 1.5, "direction" to -1, "durationUs" to 5_000_000L))
        assertEquals(6.0318579, left.at(4_000_000), 1e-6)
    }

    @Test
    fun turnsByAWholeNumberOfPicturesAndAtLeastOne() {
        val picture = 2 * PI / 10
        for ((speed, durationUs, pictures) in listOf(
            Triple(1.0, 6_300_000L, 10), Triple(1.3, 3_000_000L, 6), Triple(0.1, 1_000_000L, 1),
        )) {
            val turn = DrumTurn(mapOf("speed" to speed, "durationUs" to durationUs))
            assertEquals(-pictures * picture / 2, turn.at(durationUs / 2), 1e-6)
        }
    }

    @Test
    fun neverPassesThreePicturesASecondSoTheyCannotFlash() {
        for (durationUs in 1_000_000L..6_300_000L step 50_000) {
            val turn = DrumTurn(mapOf("speed" to 9, "durationUs" to durationUs))
            val perSecond = -turn.at(durationUs / 2) * 2 / (2 * PI / 10) / (durationUs / 1_000_000.0)
            assert(perSecond <= 3) { "$perSecond pictures a second over $durationUs" }
        }
    }

    @Test
    fun holdsStillWithoutSpeed() {
        assertEquals(0.0, DrumTurn(mapOf("speed" to 0)).at(1_300_000), 0.0)
    }
}
