package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class PixelSortVideoEffectTest {

    @Test
    fun aHigherSensitivitySortsDarkerPixelsToo() {
        assertEquals(0.8f, PixelSortVideoEffect.thresholdOf(0f), 1e-6f)
        assertEquals(0.5f, PixelSortVideoEffect.thresholdOf(0.5f), 1e-6f)
        assertEquals(0.2f, PixelSortVideoEffect.thresholdOf(1f), 1e-6f)
    }

    // A point at the top, (0.5, 1) in shares of the frame with y up, is where
    // streaks running down start, and one at the bottom where they end.
    @Test
    fun theStreaksStartAtTheEdgeTheirDirectionNames() {
        fun along(direction: Int, x: Float, y: Float): Float {
            val axis = PixelSortVideoEffect.axisOf(direction)
            return x * axis[0] + y * axis[1] + axis[2]
        }
        assertEquals(0f, along(0, 0.5f, 1f), 0f)
        assertEquals(1f, along(0, 0.5f, 0f), 0f)
        assertEquals(0f, along(1, 0.5f, 0f), 0f)
        assertEquals(0f, along(2, 0f, 0.5f), 0f)
        assertEquals(0f, along(3, 1f, 0.5f), 0f)
        assertEquals(1f, along(3, 0f, 0.5f), 0f)
    }

    @Test
    fun anUnknownDirectionRunsDown() {
        assertArrayEquals(PixelSortVideoEffect.axisOf(0), PixelSortVideoEffect.axisOf(7), 0f)
    }
}
