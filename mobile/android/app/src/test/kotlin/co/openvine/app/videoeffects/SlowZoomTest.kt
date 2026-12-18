package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SlowZoomTest {

    @Test
    fun zoomsAsTheSwiftAndDartZoomsDo() {
        // Worked out independently of all three; the Swift and Dart tests pin
        // the same numbers, so the tile zooms as the renderers do.
        assertArrayEquals(
            doubleArrayOf(1.054768990745257, 0.5, 0.5),
            SlowZoom(true, 0.5, 0.5).at(0.3, 0.7),
            1e-12,
        )
        // A point by the corner is pulled in until the zoomed picture covers
        // the frame.
        assertArrayEquals(
            doubleArrayOf(1.2436293619019034, 0.4074285714285714, 0.5925714285714285),
            SlowZoom(true, 0.1, 0.9).at(0.6, 1.0),
            1e-12,
        )
        assertArrayEquals(
            doubleArrayOf(1.1662970479002026, 0.5703125, 0.4296875),
            SlowZoom(false, 0.8, 0.2).at(0.25, 0.5),
            1e-12,
        )
    }

    @Test
    fun zoomsTowardsAPointAFollowedObjectMovedItTo() {
        val zoom = SlowZoom(true, 0.5, 0.5)

        assertArrayEquals(
            SlowZoom(true, 0.1, 0.9).at(0.6, 1.0),
            zoom.at(0.6, 1.0, 0.1, 0.9),
            1e-12,
        )
    }

    @Test
    fun zoomsInFromTheWholeFrameOrOutToIt() {
        val zoomIn = SlowZoom(true, 0.6, 0.4)
        val zoomOut = SlowZoom(false, 0.6, 0.4)
        val furthest = 1 + SlowZoom.REACH

        assertArrayEquals(doubleArrayOf(1.0, 0.5, 0.5), zoomIn.at(0.0, 1.0), 1e-12)
        // A point well inside the frame ends in the middle of what shows.
        assertArrayEquals(doubleArrayOf(furthest, 0.6, 0.4), zoomIn.at(1.0, 1.0), 1e-12)
        assertArrayEquals(zoomIn.at(1.0, 1.0), zoomOut.at(0.0, 1.0), 1e-12)
        assertArrayEquals(zoomIn.at(0.0, 1.0), zoomOut.at(1.0, 1.0), 1e-12)
        // At no strength it leaves the picture as it is.
        assertArrayEquals(doubleArrayOf(1.0, 0.5, 0.5), zoomIn.at(0.6, 0.0), 1e-12)
    }

    @Test
    fun easesInAndOutWithoutAJolt() {
        val zoom = SlowZoom(true, 0.5, 0.5)
        var last = zoom.at(0.0, 1.0)[0]
        for (step in 1..100) {
            val now = zoom.at(step / 100.0, 1.0)[0]
            assertTrue("step $step", now > last)
            last = now
        }
        // It starts and ends at rest: the first and last hundredth move it
        // far less than one in the middle.
        val middle = zoom.at(0.51, 1.0)[0] - zoom.at(0.5, 1.0)[0]
        assertTrue(zoom.at(0.01, 1.0)[0] - zoom.at(0.0, 1.0)[0] < 0.05 * middle)
        assertTrue(zoom.at(1.0, 1.0)[0] - zoom.at(0.99, 1.0)[0] < 0.05 * middle)
    }

    @Test
    fun neverShowsAnEdgeOfTheFrame() {
        val points = doubleArrayOf(0.0, 0.1, 0.35, 0.5, 0.8, 1.0)
        for (zoomIn in listOf(true, false)) {
            for (x in points) {
                for (y in points) {
                    val zoom = SlowZoom(zoomIn, x, y)
                    for (strength in doubleArrayOf(0.2, 0.7, 1.0)) {
                        for (step in 0..200) {
                            val at = zoom.at(step / 200.0, strength)
                            val half = 0.5 / at[0]
                            for (middle in listOf(at[1], at[2])) {
                                val reason = "$zoomIn $x $y $strength $step"
                                assertTrue(reason, middle - half >= -1e-12)
                                assertTrue(reason, middle + half <= 1 + 1e-12)
                            }
                        }
                    }
                }
            }
        }
    }

    @Test
    fun movesOverTheEffectsOwnWindow() {
        assertEquals(0.0, SlowZoom.progressOf(0, 4_000_000), 0.0)
        assertEquals(0.5, SlowZoom.progressOf(2_000_000, 4_000_000), 0.0)
        assertEquals(1.0, SlowZoom.progressOf(4_000_000, 4_000_000), 0.0)
        // Before and past its window it holds where it starts and ends.
        assertEquals(0.0, SlowZoom.progressOf(-300_000, 4_000_000), 0.0)
        assertEquals(1.0, SlowZoom.progressOf(5_000_000, 4_000_000), 0.0)
        // A window of unknown length lasts the longest video.
        assertEquals(0.5, SlowZoom.progressOf(3_150_000, 0), 1e-12)
    }
}
