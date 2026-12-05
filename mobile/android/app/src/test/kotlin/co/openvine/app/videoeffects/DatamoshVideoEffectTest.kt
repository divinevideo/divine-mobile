package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class DatamoshVideoEffectTest {

    @Test
    fun theReferenceLiesThreeToTwelveFramesBackWithTwoFramesEvenlyBetween() {
        assertArrayEquals(intArrayOf(1, 2, 3), DatamoshVideoEffect.framesBackOf(0f))
        assertArrayEquals(intArrayOf(3, 5, 8), DatamoshVideoEffect.framesBackOf(0.5f))
        assertArrayEquals(intArrayOf(3, 6, 9), DatamoshVideoEffect.framesBackOf(0.7f))
        assertArrayEquals(intArrayOf(4, 8, 12), DatamoshVideoEffect.framesBackOf(1f))
    }

    @Test
    fun anIntensityOutsideItsRangeReadsAsItsNearestEnd() {
        assertArrayEquals(DatamoshVideoEffect.framesBackOf(0f), DatamoshVideoEffect.framesBackOf(-1f))
        assertArrayEquals(DatamoshVideoEffect.framesBackOf(1f), DatamoshVideoEffect.framesBackOf(3f))
    }

    @Test
    fun theGridKeepsItsBlocksAboutSquareWithSixtyAlongTheLongerSide() {
        assertEquals(34 to 60, DatamoshMotion.gridOf(1080, 1920))
        assertEquals(60 to 34, DatamoshMotion.gridOf(1920, 1080))
        assertEquals(60 to 60, DatamoshMotion.gridOf(1080, 1080))
        assertEquals(48 to 60, DatamoshMotion.gridOf(1080, 1350))
    }

    @Test
    fun aVeryNarrowFrameStillGetsOneBlockAcrossIt() {
        assertEquals(60 to 1, DatamoshMotion.gridOf(4000, 10))
        assertEquals(1 to 60, DatamoshMotion.gridOf(10, 4000))
    }
}
