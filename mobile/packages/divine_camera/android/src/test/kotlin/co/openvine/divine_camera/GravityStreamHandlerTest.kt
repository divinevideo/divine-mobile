package co.openvine.divine_camera

import android.view.Surface
import org.junit.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

/*
 * The level draws the horizon from this vector, so it must point toward the
 * ground in the screen's axes like iOS's Core Motion, whatever way the
 * display is turned: a tablet held in its natural landscape reads the same
 * as a phone held upright when the drawn picture is upright.
 */
internal class GravityStreamHandlerTest {
    private val g = 9.81f

    @Test
    fun flipsAnUprightPhoneToPointDown() {
        assertVector(listOf(0.0, -1.0, 0.0), screenGravity(0f, g, 0f, Surface.ROTATION_0))
    }

    @Test
    fun pointsIntoTheScreenWhenLyingFaceUp() {
        assertVector(listOf(0.0, 0.0, -1.0), screenGravity(0f, 0f, g, Surface.ROTATION_0))
    }

    @Test
    fun readsUprightWhenTheDisplayFollowsADeviceTurnedCounterclockwise() {
        // Turned counterclockwise, the device's x axis points up.
        assertVector(listOf(0.0, -1.0, 0.0), screenGravity(g, 0f, 0f, Surface.ROTATION_90))
    }

    @Test
    fun readsUprightWhenTheDisplayIsUpsideDown() {
        assertVector(listOf(0.0, -1.0, 0.0), screenGravity(0f, -g, 0f, Surface.ROTATION_180))
    }

    @Test
    fun readsUprightWhenTheDisplayFollowsADeviceTurnedClockwise() {
        assertVector(listOf(0.0, -1.0, 0.0), screenGravity(-g, 0f, 0f, Surface.ROTATION_270))
    }

    @Test
    fun normalizesTheReadingToUnitLength() {
        assertVector(listOf(-0.6, -0.8, 0.0), screenGravity(3f, 4f, 0f, Surface.ROTATION_0))
    }

    @Test
    fun dropsAReadingWithNoLength() {
        assertNull(screenGravity(0f, 0f, 0f, Surface.ROTATION_0))
    }
}

private fun assertVector(expected: List<Double>, actual: List<Double>?) {
    requireNotNull(actual)
    assertEquals(expected.size, actual.size)
    expected.zip(actual).forEach { (e, a) -> assertEquals(e, a, 1e-6) }
}
