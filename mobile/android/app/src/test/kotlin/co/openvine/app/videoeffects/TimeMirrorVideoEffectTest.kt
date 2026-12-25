package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class TimeMirrorVideoEffectTest {

    @Test
    fun theMirroredHalfLagsTwelveFramesTimesTheDelay() {
        assertEquals(4, TimeMirrorVideoEffect.framesOf(mapOf("delay" to 0.34)))
        assertEquals(12, TimeMirrorVideoEffect.framesOf(emptyMap()))
        assertEquals(36, TimeMirrorVideoEffect.framesOf(mapOf("delay" to 3.0)))
    }

    // The time split's longest delay keeps 18 whole frames.
    @Test
    fun longDelaysKeepNoMoreOfTheEarlierFramesThanTheTimeSplit() {
        assertEquals(1f, TimeMirrorVideoEffect.historyScaleOf(12), 0f)
        assertEquals(1f, TimeMirrorVideoEffect.historyScaleOf(18), 0f)
        val scale = TimeMirrorVideoEffect.historyScaleOf(36)
        assertEquals(18f, 36 * scale * scale, 0.01f)
    }
}
