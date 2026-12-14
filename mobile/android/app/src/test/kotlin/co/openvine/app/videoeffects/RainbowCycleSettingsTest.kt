package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.cos

class RainbowCycleSettingsTest {

    @Test
    fun aRainbowCycleWithoutSettingsTurnsOnceEveryFiveSeconds() {
        val settings = RainbowCycleSettings(mapOf("intensity" to 0.7))

        assertEquals(1f, settings.speed)
        assertEquals(0.0, settings.loopSeconds, 0.0)
        assertEquals(0.2, settings.turnsPerSecond, 1e-12)
    }

    @Test
    fun readsTheSpeedUnderTheKeyTheDartCatalogStoresItAndKeepsItInRange() {
        assertEquals(2.5f, RainbowCycleSettings(mapOf("speed" to 2.5)).speed)
        assertEquals(0.25f, RainbowCycleSettings(mapOf("speed" to 0.0)).speed)
        assertEquals(3f, RainbowCycleSettings(mapOf("speed" to 10.0)).speed)
    }

    @Test
    fun fitsAWholeNumberOfTurnsIntoTheWindowSoTheVideoLoopsWithoutAJump() {
        // 6.3 s at the default pace holds 1.26 turns: one turn over the video.
        val longest = RainbowCycleSettings(mapOf("durationUs" to 6_300_000))
        assertEquals(6.3, longest.loopSeconds, 1e-12)
        assertEquals(1 / 6.3, longest.turnsPerSecond, 1e-12)
        assertEquals(0f, RainbowCycle.angleAt(0, longest.turnsPerSecond))
        // The window's end shows what its start did: a whole turn round.
        assertEquals(1.0, cos(RainbowCycle.angleAt(6_300_000, longest.turnsPerSecond).toDouble()), 1e-6)

        // Twice as fast it holds 2.52 turns, rounded to three.
        val faster = RainbowCycleSettings(mapOf("durationUs" to 6_300_000, "speed" to 2.0))
        assertEquals(3 / 6.3, faster.turnsPerSecond, 1e-12)
    }

    @Test
    fun takesTheWholeTurnBelowWhenTheNearestWouldTurnTooFast() {
        // At the fastest pace 3.2 s holds 1.92 turns: two would be 0.625 a
        // second, past the cap, so it takes one. 2.4 s holds 1.44, whose
        // nearest whole number is already the one below.
        assertEquals(1 / 3.2, RainbowCycle.turnsPerSecond(3.0, 3.2), 1e-12)
        assertEquals(1 / 2.4, RainbowCycle.turnsPerSecond(3.0, 2.4), 1e-12)
        // 5 s holds exactly three, which the cap allows.
        assertEquals(0.6, RainbowCycle.turnsPerSecond(3.0, 5.0), 1e-12)
    }

    @Test
    fun keepsTheAskedPaceInAWindowTooShortForAWholeTurn() {
        assertEquals(0.6, RainbowCycle.turnsPerSecond(3.0, 1.0), 1e-12)
        assertEquals(0.05, RainbowCycle.turnsPerSecond(0.25, 6.3), 1e-12)
    }

    @Test
    fun holdsTheHuesStillAThirdOfTheWayRoundInAWindowTooShortToLoopSafely() {
        // A 0.3 s video at the fastest pace would swing a red back and forth
        // more than three times a second as it loops.
        val short = RainbowCycleSettings(mapOf("durationUs" to 300_000, "speed" to 3.0))
        assertEquals(0.0, short.turnsPerSecond, 0.0)
        val still = (2 * PI / 3).toFloat()
        assertEquals(still, RainbowCycle.angleAt(0, short.turnsPerSecond), 1e-6f)
        assertEquals(still, RainbowCycle.angleAt(299_000, short.turnsPerSecond), 1e-6f)
        assertEquals(0.0, RainbowCycle.turnsPerSecond(1.0, 0.499), 0.0)
        // From half a second on it turns again.
        assertEquals(0.2, RainbowCycle.turnsPerSecond(1.0, 0.5), 1e-12)
    }

    @Test
    fun neverTurnsFasterThanTheFlashCapAtAnySpeedOverAnyWindow() {
        // The red flash rule flags seven changes within a second; a turn
        // brings two, so 0.6 turns a second keeps a saturated red picture
        // far below it. `rainbow_cycle_test.dart` renders that pace through
        // the flash detector.
        assertEquals(0.6, RainbowCycle.MAX_TURNS_PER_SECOND, 1e-12)
        var fastest = 0.0
        for (windowMs in 1..10_000) {
            for (step in 0..44) {
                val speed = 0.25 + step * 0.0625
                val rate = RainbowCycle.turnsPerSecond(speed, windowMs / 1000.0)
                fastest = maxOf(fastest, rate)
                assertTrue("$speed at $windowMs ms: $rate", rate <= RainbowCycle.MAX_TURNS_PER_SECOND + 1e-12)
                assertEquals(
                    "$speed at $windowMs ms: $rate",
                    windowMs >= 500,
                    rate > 0,
                )
            }
        }
        assertEquals(RainbowCycle.MAX_TURNS_PER_SECOND, fastest, 1e-12)
    }

    @Test
    fun turnsTheHuesFromNoneAtTheStartRoundTheWheelOverTime() {
        assertEquals(0f, RainbowCycle.angleAt(0, 0.2))
        assertEquals((PI / 2).toFloat(), RainbowCycle.angleAt(1_250_000, 0.2), 1e-6f)
        assertEquals(PI.toFloat(), RainbowCycle.angleAt(2_500_000, 0.2), 1e-6f)
        // Past a whole turn it starts round again rather than growing.
        assertEquals((PI / 2).toFloat(), RainbowCycle.angleAt(61_250_000, 0.2), 1e-4f)
    }
}
