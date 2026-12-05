package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class TapeRewindSweepTest {

    @Test
    fun theIntensityStepsFiveToEightFramesBackPerEarlierFrame() {
        assertEquals(5, TapeRewindSweep.stepOf(0f))
        assertEquals(7, TapeRewindSweep.stepOf(0.5f))
        assertEquals(7, TapeRewindSweep.stepOf(0.7f))
        assertEquals(8, TapeRewindSweep.stepOf(1f))
        assertEquals(8, TapeRewindSweep.stepOf(3f))
    }

    // The preview keeps 64 frames, every frame of a 30 fps clip up to about
    // 1.11x speed: 63 frames of the clip, 56.7 of the timeline at that speed.
    @Test
    fun theFurthestSweepStaysWithinTheFramesThePreviewKeepsAtAnySpeed() {
        assertEquals(56, TapeRewindSweep.EARLIER_FRAMES * TapeRewindSweep.stepOf(1f))
    }

    @Test
    fun aSweepShowsEachEarlierFrameForTwoFramesNewestFirstThenStartsOver() {
        val shown = (0L until 16L).map { TapeRewindSweep.shownOf(it) }
        assertEquals(listOf(1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 1, 1), shown)
    }

    @Test
    fun framesAreCountedFromTheEffectsStartWithAMillisecondToSpare() {
        assertEquals(0L, TapeRewindSweep.frameOf(0L))
        assertEquals(0L, TapeRewindSweep.frameOf(-5_000L))
        assertEquals(3L, TapeRewindSweep.frameOf(TimeVideoEffects.frameOffsetUs(3)))
        assertEquals(3L, TapeRewindSweep.frameOf(TimeVideoEffects.frameOffsetUs(3) - 500L))
        assertEquals(2L, TapeRewindSweep.frameOf(TimeVideoEffects.frameOffsetUs(3) - 2_000L))
    }

    @Test
    fun theBandsTearWiderOverTheJumpBackToThePresent() {
        assertEquals(1f, TapeRewindSweep.burstOf(0L))
        assertEquals(0.5f, TapeRewindSweep.burstOf(1L))
        assertEquals(0f, TapeRewindSweep.burstOf(2L))
        assertEquals(0f, TapeRewindSweep.burstOf(13L))
        assertEquals(1f, TapeRewindSweep.burstOf(14L))
    }
}
