package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class LensFlareSearchTest {

    @Test
    fun theGridKeepsItsCellsAboutSquareWithThirtyTwoAlongTheLongerSide() {
        assertEquals(18 to 32, LensFlareSearch.gridOf(1080, 1920))
        assertEquals(32 to 18, LensFlareSearch.gridOf(1920, 1080))
        assertEquals(32 to 32, LensFlareSearch.gridOf(1080, 1080))
        assertEquals(26 to 32, LensFlareSearch.gridOf(1080, 1350))
    }

    @Test
    fun aVeryNarrowFrameStillGetsOneCellAcrossIt() {
        // The shaders read at most 32 cells along either side.
        assertEquals(32 to 1, LensFlareSearch.gridOf(4000, 10))
        assertEquals(1 to 32, LensFlareSearch.gridOf(10, 4000))
    }
}
