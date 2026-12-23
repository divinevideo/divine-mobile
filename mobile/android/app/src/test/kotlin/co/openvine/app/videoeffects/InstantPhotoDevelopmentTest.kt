package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class InstantPhotoDevelopmentTest {

    private fun developed(effectTimeUs: Long, vararg params: Pair<String, Any?>) =
        InstantPhotoDevelopment(mapOf(*params)).at(effectTimeUs)

    @Test
    fun developsEvenlyOverItsTimeAndThenStaysFinished() {
        assertEquals(0f, developed(0), 0f)
        assertEquals(0.25f, developed(500_000), 1e-6f)
        assertEquals(0.5f, developed(2_000_000, "developUs" to 4_000_000), 1e-6f)
        assertEquals(1f, developed(9_000_000), 0f)
    }

    @Test
    fun finishesBeforeAShortWindowEnds() {
        assertEquals(0.5f, developed(400_000, "durationUs" to 1_000_000L), 1e-6f)
        assertEquals(1f, developed(800_000, "durationUs" to 1_000_000L), 1e-6f)
        // A long window leaves the time to develop as it is.
        assertEquals(0.25f, developed(500_000, "durationUs" to 6_000_000L), 1e-6f)
    }

    @Test
    fun showsTheFinishedPhotoFromTheStartWithNoTimeToDevelop() {
        assertEquals(1f, developed(0, "developUs" to 0), 0f)
    }
}
