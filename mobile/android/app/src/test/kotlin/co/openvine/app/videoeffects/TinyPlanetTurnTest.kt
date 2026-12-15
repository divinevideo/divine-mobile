package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.PI
import kotlin.math.floor

class TinyPlanetTurnTest {

    private fun turn(vararg params: Pair<String, Any?>) = TinyPlanetTurn(mapOf(*params))

    @Test
    fun aPlanetWithoutSettingsStandsStillTheRightWayUp() {
        val still = turn("intensity" to 0.7, "durationUs" to 6_000_000L)

        assertEquals(0f, still.at(0), 0f)
        assertEquals(0f, still.at(4_200_000), 0f)
    }

    @Test
    fun turnsThePlanetClockwiseByTheAngleSetInDegrees() {
        assertEquals((PI / 2).toFloat(), turn("angle" to 90).at(0), 1e-6f)
        assertEquals((-PI / 4).toFloat(), turn("angle" to -45.0).at(3_000_000), 1e-6f)
    }

    @Test
    fun keepsTheAngleWithinTheCatalogRange() {
        assertEquals(PI.toFloat(), turn("angle" to 400).at(0), 1e-6f)
        assertEquals((-PI).toFloat(), turn("angle" to -400).at(0), 1e-6f)
        assertEquals(0f, turn("angle" to Double.NaN).at(0), 0f)
    }

    @Test
    fun spinsWholeTurnsOverTheWindowSoALoopEndsWhereItBegan() {
        val once = turn("spin" to 1, "durationUs" to 6_000_000L)
        assertEquals((PI / 2).toFloat(), once.at(1_500_000), 1e-5f)
        assertEquals(PI.toFloat(), once.at(3_000_000), 1e-5f)
        assertEquals(0f, once.at(6_000_000), 1e-5f)

        val twice = turn("spin" to 2, "angle" to 30, "durationUs" to 4_000_000L)
        assertEquals((PI / 6 + PI).toFloat(), twice.at(1_000_000), 1e-5f)
        assertEquals((PI / 6).toFloat(), twice.at(4_000_000), 1e-5f)
    }

    @Test
    fun spinsAnticlockwiseInTheOtherDirection() {
        val back = turn("spin" to 1, "direction" to -1, "durationUs" to 6_000_000L)

        assertEquals((3 * PI / 2).toFloat(), back.at(1_500_000), 1e-5f)
    }

    @Test
    fun roundsTheSpinToWholeTurnsWithinTheCatalogRange() {
        val window = 8_000_000L
        assertEquals(
            (PI / 2).toFloat(),
            turn("spin" to 1.4, "durationUs" to window).at(window / 4),
            1e-5f,
        )
        assertEquals(
            (3 * PI / 2).toFloat(),
            turn("spin" to 9, "durationUs" to window).at(window / 4),
            1e-5f,
        )
        assertEquals(0f, turn("spin" to 0.3, "durationUs" to window).at(window / 4), 0f)
    }

    @Test
    fun spreadsItsTurnsOverSixSecondsWithoutAWindow() {
        assertEquals(PI.toFloat(), turn("spin" to 1).at(3_000_000), 1e-5f)
        assertEquals(PI.toFloat(), turn("spin" to 2).at(1_500_000), 1e-5f)
    }

    @Test
    fun scalesUnwrappedSpinByRolledSoFadeInAndIntegerCrossingsStaySmooth() {
        val back = turn("spin" to 1, "direction" to -1, "durationUs" to 6_000_000L)
        // Early in an anticlockwise fade-in, the turn moves gently anticlockwise
        // instead of wrapping to +2*PI before scaling by rolled.
        val early = back.at(60_000, rolled = 0.5).toDouble()
        val expectedEarly = 2 * PI - 2 * PI * (60_000.0 / 6_000_000.0) * 0.5
        assertEquals(expectedEarly, early, 1e-5)

        // Crossing an integer turn while rolled < 1 advances continuously.
        val fast = turn("spin" to 3, "durationUs" to 6_000_000L)
        val before = fast.at(3_990_000, rolled = 0.74).toDouble()
        val after = fast.at(4_010_000, rolled = 0.74).toDouble()
        assertEquals(2 * PI * 0.01 * 0.74, after - before, 1e-4)
    }

    @Test
    fun keepsSpinningSteadilyWhileTheSoundRollsOnlyTheAngle() {
        // Following the sound late in its window, a loud, a quiet and a silent
        // frame roll the planet to 1, 0.2 and 0 while its fades leave the
        // spin at 1. Scaled by the sound too, the quiet frame would stand
        // more than two turns behind the loud one.
        val planet = turn("spin" to 3, "angle" to 60, "durationUs" to 6_000_000L)
        val timeUs = 4_900_000L
        val spin = 2 * PI * 3 * (timeUs / 6_000_000.0)

        for ((rolled, angle) in listOf(1.0 to PI / 3, 0.2 to PI / 3 * 0.2, 0.0 to 0.0)) {
            assertEquals(wrapped(angle + spin), planet.at(timeUs, rolled, spun = 1.0), 1e-5f)
        }
    }

    private fun wrapped(radians: Double) = (radians - 2 * PI * floor(radians / (2 * PI))).toFloat()
}
