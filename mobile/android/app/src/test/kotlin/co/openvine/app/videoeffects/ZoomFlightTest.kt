package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class ZoomFlightTest {

    @Test
    fun fliesAsTheSwiftOneDoes() {
        // Worked out independently of both; the Swift test pins the same numbers.
        assertEquals(0.3174603, ZoomFlight(emptyMap()).at(1_000_000), 1e-6)
        val fast = mapOf("speed" to 1.7, "durationUs" to 5_000_000L)
        assertEquals(0.4, ZoomFlight(fast).at(4_000_000), 1e-9)
        assertEquals(0.6, ZoomFlight(fast + ("direction" to -1)).at(4_000_000), 1e-9)
    }

    @Test
    fun takesAWholeNumberOfStepsOverItsWindowAndAtLeastOne() {
        for (direction in listOf(1, -1)) {
            val flight = ZoomFlight(mapOf("speed" to 0.1, "durationUs" to 1_000_000L, "direction" to direction))
            assertEquals(0.0, flight.at(0), 0.0)
            assertEquals(if (direction > 0) 0.25 else 0.75, flight.at(250_000), 1e-9)
            assertEquals(0.0, flight.at(1_000_000), 0.0)
        }
    }

    @Test
    fun holdsStillWithoutSpeed() {
        assertEquals(0.0, ZoomFlight(mapOf("speed" to 0)).at(1_300_000), 0.0)
        assertEquals(0.0, ZoomFlight(mapOf("speed" to 0, "direction" to -1)).at(1_300_000), 0.0)
    }

    @Test
    fun growsItsPrintWithTheIntensity() {
        assertEquals(0.2f, EndlessZoomVideoEffect.shareOf(0f), 1e-6f)
        assertEquals(0.6f, EndlessZoomVideoEffect.shareOf(1f), 1e-6f)
    }
}
