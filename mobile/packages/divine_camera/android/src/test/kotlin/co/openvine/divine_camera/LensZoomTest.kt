package co.openvine.divine_camera

import org.junit.Test
import kotlin.test.assertEquals

/*
 * Mid-take the recorder cannot switch lenses, so a zoom past the telephoto
 * or below 1x stays on the lens in use. That lens must zoom as close to the
 * request as it can, not take the other lens's ratio: on the main camera
 * the telephoto's ratio for 3.5x is 1.17x, which made the picture jump out.
 */
internal class LensZoomTest {
    @Test
    fun zoomsTheMainCameraPastTheTelephotoThreshold() {
        assertEquals(3.5f, nativeZoomOnLens(3.5f, 1f, 1f, 10f))
    }

    @Test
    fun holdsTheMainCameraAtItsWidestBelowOneX() {
        assertEquals(1f, nativeZoomOnLens(0.8f, 1f, 1f, 10f))
    }

    @Test
    fun keepsTheTelephotoAtItsWidestBelowItsRatio() {
        // A telephoto at 3x the main view shows 2.5x at best as 3x.
        assertEquals(1f, nativeZoomOnLens(2.5f, 3f, 1f, 10f))
    }

    @Test
    fun zoomsTheUltraWideWithinItsRange() {
        assertEquals(1.6f, nativeZoomOnLens(0.8f, 0.5f, 1f, 8f))
    }

    @Test
    fun reportsTheRequestTheLensAppliedUnclamped() {
        val native = nativeZoomOnLens(0.7f, 0.6f, 1f, 8f)
        assertEquals(0.7f, virtualZoomShown(0.7f, 0.6f, native))
    }

    @Test
    fun reportsTheClampedZoomInsideTheTelephotoHysteresisBand() {
        // A 3x telephoto stays selected down to 2.97x, but it cannot show
        // less than 3x, so 2.98x must come back as 3x.
        val native = nativeZoomOnLens(2.98f, 3f, 1f, 10f)
        assertEquals(1f, native)
        assertEquals(3f, virtualZoomShown(2.98f, 3f, native))
    }

    @Test
    fun reportsTheClampedZoomPastTheLensMaximum() {
        val native = nativeZoomOnLens(12f, 1f, 1f, 10f)
        assertEquals(10f, virtualZoomShown(12f, 1f, native))
    }
}
