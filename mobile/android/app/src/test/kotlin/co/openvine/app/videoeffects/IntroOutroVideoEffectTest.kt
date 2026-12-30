package co.openvine.app.videoeffects

import co.openvine.app.videoeffects.IntroOutroVideoEffect.Style
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class IntroOutroVideoEffectTest {

    @Test
    fun branchesOnTheIndexOfTheDartLookAndNamesItsIdsAfterIt() {
        val looks = listOf(
            "Fade", "Circle", "Cinema", "Curtain", "Focus", "Tv", "Countdown", "Glitch", "Pixelate", "Shutter",
            "Blinds", "Eyes", "Ink", "Zipper", "Burn", "Fog", "Wiper", "ScratchCard", "Balloons", "Clouds",
            "Petals",
        )
        assertEquals(looks.size, Style.values().size)
        for ((index, style) in Style.values().withIndex()) {
            assertEquals(style.name, index.toFloat(), style.shaderValue)
            assertEquals(style.name, "divine.intro${looks[index]}", style.introId)
        }
    }

    @Test
    fun givesEveryLookAnOutroButTheCountdown() {
        assertNull(Style.COUNTDOWN.outroId)
        for (style in Style.values().filter { it != Style.COUNTDOWN }) {
            assertEquals(style.name, style.introId.replace("divine.intro", "divine.outro"), style.outroId)
        }
    }

    @Test
    fun countsTheCountdownDownOverASecondAndAHalfAndEveryOtherLookOverASecond() {
        assertEquals(1_500_000L, Style.COUNTDOWN.defaultDurationUs)
        for (style in Style.values().filter { it != Style.COUNTDOWN }) {
            assertEquals(style.name, 1_000_000L, style.defaultDurationUs)
        }
    }

    @Test
    fun theClockRunsAcrossTheWindowAndStopsAtItsEnds() {
        assertEquals(0.0, IntroOutroProgress.progress(1_500_000, -200_000), 0.0)
        assertEquals(0.0, IntroOutroProgress.progress(1_500_000, 0), 0.0)
        // A third of the way through, the countdown turns from 3 to 2.
        assertEquals(1.0 / 3, IntroOutroProgress.progress(1_500_000, 500_000), 1e-12)
        assertEquals(1.0, IntroOutroProgress.progress(1_500_000, 1_500_000), 0.0)
        assertEquals(1.0, IntroOutroProgress.progress(1_500_000, 4_000_000), 0.0)
    }

    @Test
    fun theFilmAndTheGlitchCountSecondsUpToTheEndOfTheWindow() {
        assertEquals(0.0, IntroOutroProgress.seconds(1_000_000, -300_000), 0.0)
        assertEquals(0.25, IntroOutroProgress.seconds(1_000_000, 250_000), 0.0)
        assertEquals(1.0, IntroOutroProgress.seconds(1_000_000, 1_000_000), 0.0)
        assertEquals(1.0, IntroOutroProgress.seconds(1_000_000, 3_000_000), 0.0)
    }

    @Test
    fun readsTheShapeOfTheCircleAsAWholeShapeAndACircleWhenItIsMissing() {
        assertEquals(0f, IntroOutroVideoEffect.irisOf(emptyMap()), 0f)
        assertEquals(1f, IntroOutroVideoEffect.irisOf(mapOf("iris" to 1)), 0f)
        assertEquals(2f, IntroOutroVideoEffect.irisOf(mapOf("iris" to 2.4)), 0f)
        assertEquals(5f, IntroOutroVideoEffect.irisOf(mapOf("iris" to 9)), 0f)
        assertEquals(0f, IntroOutroVideoEffect.irisOf(mapOf("iris" to -1)), 0f)
        assertEquals(0f, IntroOutroVideoEffect.irisOf(mapOf("iris" to Double.NaN)), 0f)
        assertEquals(0f, IntroOutroVideoEffect.irisOf(mapOf("iris" to "heart")), 0f)
    }
}
