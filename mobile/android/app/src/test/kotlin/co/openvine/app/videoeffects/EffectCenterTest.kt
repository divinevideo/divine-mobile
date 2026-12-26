package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class EffectCenterTest {

    @Test
    fun sitsWhereItsSettingsPutItWithoutAPath() {
        val center = EffectCenter.of(mapOf("centerX" to 0.2, "centerY" to 0.7))

        assertFalse(center.moves)
        for (t in listOf(0L, 500_000L, 6_000_000L)) {
            assertArrayEquals(floatArrayOf(0.2f, 0.7f), center.at(t), 1e-6f)
        }
    }

    @Test
    fun movesAlongItsPathBetweenTwoPlacesOnAStraightLine() {
        val center = EffectCenter.of(
            mapOf(
                "centerX" to 0.5,
                "centerY" to 0.5,
                "centerPath" to listOf(0.1, 0.2, 0.5, 0.6, 0.9, 0.2),
                "centerPathStepUs" to 100_000,
            ),
        )

        assertTrue(center.moves)
        assertArrayEquals(floatArrayOf(0.1f, 0.2f), center.at(0), 1e-6f)
        assertArrayEquals(floatArrayOf(0.3f, 0.4f), center.at(50_000), 1e-6f)
        assertArrayEquals(floatArrayOf(0.5f, 0.6f), center.at(100_000), 1e-6f)
        assertArrayEquals(floatArrayOf(0.8f, 0.3f), center.at(175_000), 1e-6f)
    }

    @Test
    fun keepsTheFirstPlaceBeforeItsWindowAndTheLastPastItsPath() {
        val center = EffectCenter.of(
            mapOf(
                "centerPath" to doubleArrayOf(0.1, 0.2, 0.9, 0.8),
                "centerPathStepUs" to 100_000.0,
            ),
        )

        assertArrayEquals(floatArrayOf(0.1f, 0.2f), center.at(-50_000), 1e-6f)
        assertArrayEquals(floatArrayOf(0.9f, 0.8f), center.at(100_000), 1e-6f)
        assertArrayEquals(floatArrayOf(0.9f, 0.8f), center.at(3_000_000), 1e-6f)
    }

    @Test
    fun ignoresAPathItCannotRead() {
        for (params in listOf(
            mapOf("centerPath" to listOf(0.1, 0.2, 0.3), "centerPathStepUs" to 100_000),
            mapOf("centerPath" to listOf(0.1, 0.2), "centerPathStepUs" to 0),
            mapOf("centerPath" to "nope", "centerPathStepUs" to 100_000),
        )) {
            val center = EffectCenter.of(params + mapOf("centerX" to 0.3, "centerY" to 0.4))

            assertFalse(center.moves)
            assertArrayEquals(floatArrayOf(0.3f, 0.4f), center.at(50_000), 1e-6f)
        }
    }

    @Test
    fun keepsAPlaceOutsideTheFrameInsideIt() {
        val center = EffectCenter(
            floatArrayOf(0.5f, 0.5f),
            floatArrayOf(-0.2f, 1.4f, 0.5f, 0.5f),
            100_000.0,
        )

        assertArrayEquals(floatArrayOf(0f, 1f), center.at(0), 1e-6f)
    }
}
