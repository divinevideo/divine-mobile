package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class HeartbeatPulseTest {

    @Test
    fun pumpsAndSwellsAsTheSwiftAndDartPulsesDo() {
        // Worked out independently of all three; the Swift and Dart tests pin
        // the same numbers, so the tile beats as the renderers do.
        val cases = listOf(
            Triple(0.05, 0.9942659075715219, 0.9505087124623928),
            Triple(0.13, 0.4369148613280988, 0.7881209991143356),
            Triple(0.3, 0.6440563180737157, 0.9513610737876592),
            Triple(0.62, 0.0011433453410998199, 0.019446034716361006),
        )
        for ((seconds, pump, swell) in cases) {
            assertEquals("pump at $seconds s", pump, HeartbeatPulse.pumpAt(seconds), 1e-12)
            assertEquals("swell at $seconds s", swell, HeartbeatPulse.swellAt(seconds), 1e-12)
        }
    }

    @Test
    fun beatsLubThenAWeakerDub() {
        val lub = HeartbeatPulse.pumpAt(HeartbeatPulse.PUMP_RISE_SECONDS)
        val dub = HeartbeatPulse.pumpAt(HeartbeatPulse.DUB_SECONDS + HeartbeatPulse.PUMP_RISE_SECONDS)

        assertEquals(1.0, lub, 1e-3)
        assertEquals(HeartbeatPulse.DUB_PUMP, dub, 0.04)
        // Between the two the picture settles most of the way back.
        assertTrue(HeartbeatPulse.pumpAt(HeartbeatPulse.DUB_SECONDS) < 0.1)
    }

    @Test
    fun startsAndEndsAtRestSoOneBeatLeadsIntoTheNext() {
        val endSeconds = HeartbeatPulse.BEAT_US / 1_000_000.0
        for (seconds in doubleArrayOf(-0.1, 0.0, endSeconds, endSeconds + 0.1)) {
            assertEquals("pump at $seconds s", 0.0, HeartbeatPulse.pumpAt(seconds), 1e-12)
            assertEquals("swell at $seconds s", 0.0, HeartbeatPulse.swellAt(seconds), 1e-12)
        }
    }

    @Test
    fun aCloseBeatFinishesBeforeTheNextBeatStarts() {
        val hits = longArrayOf(0, 400_000)
        fun ageAt(timeUs: Long) = checkNotNull(
            BassHits.ageOf(hits, HeartbeatPulse.BEAT_US, HeartbeatPulse.BEAT_US, timeUs, fitToNextHit = true),
        ).toDouble()

        val dub = ageAt(170_000)
        assertTrue(HeartbeatPulse.pumpAt(dub) > 0.6)
        val boundary = ageAt(399_999)
        assertTrue(HeartbeatPulse.pumpAt(boundary) < 1e-6)
        assertTrue(HeartbeatPulse.swellAt(boundary) < 1e-6)
        assertEquals(0.0, ageAt(400_000), 0.0)
        // No next beat: the last beat still gets its full configured length.
        assertEquals(0.3, ageAt(700_000), 1e-6)
    }

    @Test
    fun neverSwellsPastFull() {
        for (step in 0..700) {
            val seconds = step / 1000.0
            assertTrue(HeartbeatPulse.swellAt(seconds) <= 1.0)
            assertTrue(HeartbeatPulse.pumpAt(seconds) <= 1.0 + 1e-12)
        }
    }
}
