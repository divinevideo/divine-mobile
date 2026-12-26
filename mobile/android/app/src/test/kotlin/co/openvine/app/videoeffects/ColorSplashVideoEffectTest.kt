package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.acos
import kotlin.math.atan2

class ColorSplashVideoEffectTest {

    private fun rgbOf(argb: Long) = floatArrayOf(
        ((argb shr 16) and 0xFF) / 255f,
        ((argb shr 8) and 0xFF) / 255f,
        (argb and 0xFF) / 255f,
    )

    private fun hueOf(argb: Long): Double {
        val key = ColorSplashVideoEffect.keyOf(rgbOf(argb))
        return Math.toDegrees(atan2(key[1].toDouble(), key[0].toDouble()))
    }

    /** The turn between the hues of two picks, as the shader measures it. */
    private fun turnBetween(a: Long, b: Long): Double {
        val ka = ColorSplashVideoEffect.keyOf(rgbOf(a))
        val kb = ColorSplashVideoEffect.keyOf(rgbOf(b))
        val cos = (ka[0] * kb[0] + ka[1] * kb[1]).toDouble().coerceIn(-1.0, 1.0)
        return Math.toDegrees(acos(cos))
    }

    @Test
    fun placesThePrimaryAndSecondaryColoursEvery60DegreesFromRed() {
        assertEquals(0.0, hueOf(0xFFFF0000), 1e-4)
        assertEquals(60.0, hueOf(0xFFFFFF00), 1e-4)
        assertEquals(120.0, hueOf(0xFF00FF00), 1e-4)
        assertEquals(180.0, hueOf(0xFF00FFFF), 1e-4)
        assertEquals(-120.0, hueOf(0xFF0000FF), 1e-4)
        assertEquals(-60.0, hueOf(0xFFFF00FF), 1e-4)
    }

    @Test
    fun keepsTheRedsOnEitherSideOf0DegreesCloseTogether() {
        // A red with a touch of blue lies just below 360°, one with a touch
        // of green just above 0°; they are 20° apart, not 340°.
        assertTrue(hueOf(0xFFFF0030) < 0)
        assertTrue(hueOf(0xFFFF3000) > 0)
        assertEquals(20.4, turnBetween(0xFFFF0030, 0xFFFF3000), 0.1)
        assertEquals(180.0, turnBetween(0xFFFF0000, 0xFF00FFFF), 1e-3)
    }

    @Test
    fun aGreyPickKeepsNoColour() {
        for (grey in longArrayOf(0xFF000000, 0xFF808080, 0xFFFFFFFF)) {
            assertArrayEquals(floatArrayOf(1f, 0f, 0f), ColorSplashVideoEffect.keyOf(rgbOf(grey)), 0f)
        }
        // A grey with a faint tint, as video noise or an eyedropper on a wall
        // gives, has no hue either.
        assertEquals(0f, ColorSplashVideoEffect.keyOf(rgbOf(0xFF848080))[2], 0f)
    }

    @Test
    fun aDarkOrPaleColourStillHasItsHue() {
        val darkRed = ColorSplashVideoEffect.keyOf(rgbOf(0xFF400000))
        assertArrayEquals(floatArrayOf(1f, 0f, 1f), darkRed, 1e-6f)
        val pink = ColorSplashVideoEffect.keyOf(rgbOf(0xFFFFC0CB))
        assertEquals(1f, pink[2], 0f)
        assertEquals(-9.4, Math.toDegrees(atan2(pink[1].toDouble(), pink[0].toDouble())), 0.1)
    }

    @Test
    fun easesFromNoHueToAFullHueBetween4And12PercentOut() {
        assertEquals(0f, ColorSplashVideoEffect.colorfulOf(0f), 0f)
        assertEquals(0f, ColorSplashVideoEffect.colorfulOf(0.04f), 0f)
        assertEquals(0.5f, ColorSplashVideoEffect.colorfulOf(0.08f), 1e-6f)
        assertEquals(1f, ColorSplashVideoEffect.colorfulOf(0.12f), 1e-6f)
        assertEquals(1f, ColorSplashVideoEffect.colorfulOf(1f), 0f)
    }
}
