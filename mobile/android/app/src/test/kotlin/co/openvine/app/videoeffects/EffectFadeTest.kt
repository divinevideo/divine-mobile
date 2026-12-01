package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class EffectFadeTest {

    private fun fade(fadeInUs: Long, fadeOutUs: Long, durationUs: Long?) = EffectFade.of(
        buildMap {
            put("fadeInUs", fadeInUs)
            put("fadeOutUs", fadeOutUs)
            if (durationUs != null) put("durationUs", durationUs)
        },
    )

    @Test
    fun anEffectWithoutAFadeShowsInFullThroughoutItsWindow() {
        val none = EffectFade.of(mapOf("intensity" to 0.7))

        assertTrue(none.isNone)
        for (t in listOf(0L, 500_000L, 3_000_000L)) assertEquals(1f, none.at(t))
    }

    @Test
    fun growsFromNothingOverTheFadeInAlongAnEaseInOutCurve() {
        val fadeIn = fade(1_000_000, 0, 3_000_000)

        assertEquals(0f, fadeIn.at(0))
        assertEquals(0.15625f, fadeIn.at(250_000), 1e-6f)
        assertEquals(0.5f, fadeIn.at(500_000), 1e-6f)
        assertEquals(1f, fadeIn.at(1_000_000))
        assertEquals(1f, fadeIn.at(2_999_999))
    }

    @Test
    fun shrinksToNothingOverTheFadeOutAtTheEndOfItsWindow() {
        val fadeOut = fade(0, 1_000_000, 3_000_000)

        assertEquals(1f, fadeOut.at(2_000_000))
        assertEquals(0.5f, fadeOut.at(2_500_000), 1e-6f)
        assertEquals(0f, fadeOut.at(3_000_000))
    }

    @Test
    fun shrinksFadesThatOutlastTheWindowUntilTheyMeet() {
        // 3 s in and 1 s out over 2 s: 1.5 s in, 0.5 s out.
        val fades = fade(3_000_000, 1_000_000, 2_000_000)

        assertEquals(0.5f, fades.at(750_000), 1e-6f)
        assertEquals(1f, fades.at(1_500_000), 1e-6f)
        assertEquals(0.5f, fades.at(1_750_000), 1e-6f)
    }

    @Test
    fun cannotFadeOutWithoutKnowingWhereTheWindowEnds() {
        val fades = fade(1_000_000, 1_000_000, null)

        assertEquals(0.5f, fades.at(500_000), 1e-6f)
        assertEquals(1f, fades.at(60_000_000))
    }
}
