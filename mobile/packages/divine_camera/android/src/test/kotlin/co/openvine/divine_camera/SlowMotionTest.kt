package co.openvine.divine_camera

import org.junit.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/*
 * Pins which session each slow-motion rate records in and how much it is
 * slowed. 60 fps is no constrained high-speed rate on Android: binding it as
 * one fails, and a regular session's 60 fps file is only slowed if it is
 * retimed after recording.
 */
internal class SlowMotionTest {
    @Test
    fun sixtyFpsRecordsInARegularSessionAndIsRetimedToHalfSpeed() {
        assertFalse(SlowMotion.usesHighSpeedSession(60))
        assertTrue(SlowMotion.needsRetime(60))
        assertEquals(2, SlowMotion.slowdown(60))
    }

    @Test
    fun oneTwentyFpsRecordsInAHighSpeedSessionThatSlowsItToAQuarter() {
        assertTrue(SlowMotion.usesHighSpeedSession(120))
        assertFalse(SlowMotion.needsRetime(120))
        assertEquals(4, SlowMotion.slowdown(120))
    }

    @Test
    fun twoFortyFpsRecordsInAHighSpeedSessionAndPlaysAnEighthAsFast() {
        assertTrue(SlowMotion.usesHighSpeedSession(240))
        assertEquals(8, SlowMotion.slowdown(240))
    }
}
