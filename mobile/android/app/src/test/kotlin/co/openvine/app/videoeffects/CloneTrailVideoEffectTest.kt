package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class CloneTrailVideoEffectTest {

    @Test
    fun theIntensityDrawsTwoToSixCopies() {
        assertEquals(2, CloneTrailVideoEffect.copiesOf(0f))
        assertEquals(4, CloneTrailVideoEffect.copiesOf(0.5f))
        assertEquals(5, CloneTrailVideoEffect.copiesOf(0.7f))
        assertEquals(6, CloneTrailVideoEffect.copiesOf(1f))
    }

    @Test
    fun theCopiesLieFiveFramesApartTimesTheSpacing() {
        assertEquals(2, CloneTrailVideoEffect.intervalOf(0.4f))
        assertEquals(5, CloneTrailVideoEffect.intervalOf(1f))
        assertEquals(8, CloneTrailVideoEffect.intervalOf(1.6f))
        assertEquals(9, CloneTrailVideoEffect.intervalOf(1.8f))
        assertEquals(9, CloneTrailVideoEffect.intervalOf(2f))
    }

    // Within the 56 frames TapeRewindSweepTest explains the preview keeps at
    // any clip speed.
    @Test
    fun theFurthestCopyStaysWithinTheFramesThePreviewKeepsAtAnySpeed() {
        val furthest = CloneTrailVideoEffect.copiesOf(1f) * CloneTrailVideoEffect.intervalOf(1.8f)
        assertEquals(54, furthest)
    }
}
