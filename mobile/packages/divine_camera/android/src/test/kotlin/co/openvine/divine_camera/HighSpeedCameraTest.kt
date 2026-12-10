package co.openvine.divine_camera

import org.junit.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals

/*
 * Pins the geometry the Camera2 high-speed path computes itself, where
 * CameraX would otherwise: the rotation written into a take, and the crop a
 * zoom asks for on a camera without a zoom ratio control.
 */
internal class HighSpeedCameraTest {
    @Test
    fun aBackCameraTakeInPortraitCarriesTheSensorRotation() {
        assertEquals(90, HighSpeedCamera.orientationHint(90, 0, frontFacing = false))
    }

    @Test
    fun aBackCameraTakeSubtractsTheDisplayRotation() {
        assertEquals(0, HighSpeedCamera.orientationHint(90, 90, frontFacing = false))
        assertEquals(180, HighSpeedCamera.orientationHint(90, 270, frontFacing = false))
    }

    @Test
    fun aFrontCameraTakeAddsTheDisplayRotation() {
        assertEquals(270, HighSpeedCamera.orientationHint(270, 0, frontFacing = true))
        assertEquals(0, HighSpeedCamera.orientationHint(270, 90, frontFacing = true))
    }

    @Test
    fun aZoomCropsTheCenterOfTheActiveArray() {
        assertContentEquals(
            intArrayOf(1000, 750, 3000, 2250),
            HighSpeedCamera.cropRegion(0, 0, 4000, 3000, 2f),
        )
    }

    @Test
    fun aZoomCropKeepsTheActiveArrayOffset() {
        assertContentEquals(
            intArrayOf(18, 8, 4018, 3008),
            HighSpeedCamera.cropRegion(18, 8, 4000, 3000, 1f),
        )
    }
}
