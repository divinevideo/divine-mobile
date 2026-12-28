package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class EffectRoundTest {

    @Test
    fun goesOnceRoundOverItsWindowAndEndsWhereItBegan() {
        val round = EffectRound(mapOf("durationUs" to 5_000_000L))

        assertEquals(0.0, round.at(0), 0.0)
        assertEquals(0.26, round.at(1_300_000), 1e-9)
        assertEquals(0.0, round.at(5_000_000), 0.0)
    }

    @Test
    fun takesItsNaturalLengthWithoutAUsableWindow() {
        for (params in listOf(emptyMap(), mapOf("durationUs" to 0), mapOf("durationUs" to Double.NaN))) {
            assertEquals("$params", 6_300_000.0, EffectRound(params).windowUs, 0.0)
        }
    }

    @Test
    fun whatFallsInTheFourSeasonsComesDownAWholeNumberOfCells() {
        // The Swift test pins the same numbers.
        assertEquals(6f, FourSeasonsVideoEffect.rowsOf(6_300_000.0, 1f), 0f)
        assertEquals(8f, FourSeasonsVideoEffect.rowsOf(5_000_000.0, 1.7f), 0f)
        assertEquals("at least one", 1f, FourSeasonsVideoEffect.rowsOf(6_300_000.0, 0f), 0f)
    }

    @Test
    fun theSnowHasGrownShortlyBeforeTheWindowEnds() {
        assertEquals(0.0, SnowCoverVideoEffect.grownAt(0, 5_000_000.0), 0.0)
        assertEquals(0.5, SnowCoverVideoEffect.grownAt(2_250_000, 5_000_000.0), 1e-9)
        assertEquals(1.0, SnowCoverVideoEffect.grownAt(4_500_000, 5_000_000.0), 1e-9)
        assertEquals(1.0, SnowCoverVideoEffect.grownAt(5_000_000, 5_000_000.0), 0.0)
    }

    @Test
    fun theSparklerReadsItsFigureAsAWholeOneAndDrawsAHeartWithoutOne() {
        assertEquals(0f, SparklerVideoEffect.figureOf(emptyMap()), 0f)
        assertEquals(1f, SparklerVideoEffect.figureOf(mapOf("figure" to 1)), 0f)
        assertEquals(2f, SparklerVideoEffect.figureOf(mapOf("figure" to 9)), 0f)
    }
}
