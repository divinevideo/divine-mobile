package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class FilmBurnVideoEffectTest {

    @Test
    fun theHolesGrowOverTheWholeWindow() {
        assertEquals(0f, FilmBurnVideoEffect.progressOf(0, 4_000_000), 0f)
        assertEquals(0.5f, FilmBurnVideoEffect.progressOf(2_000_000, 4_000_000), 0f)
        assertEquals(1f, FilmBurnVideoEffect.progressOf(4_000_000, 4_000_000), 0f)
        // Past the window's end, as a preview that plays on can ask, and
        // before its start, as a seek can, they stay at their widest and at
        // nothing.
        assertEquals(1f, FilmBurnVideoEffect.progressOf(5_000_000, 4_000_000), 0f)
        assertEquals(0f, FilmBurnVideoEffect.progressOf(-300_000, 4_000_000), 0f)
    }

    @Test
    fun readsTheWindowAndFallsBackToThreeSeconds() {
        assertEquals(6_300_000L, FilmBurnVideoEffect.windowOf(mapOf("durationUs" to 6_300_000)))
        assertEquals(3_000_000L, FilmBurnVideoEffect.windowOf(emptyMap()))
        assertEquals(3_000_000L, FilmBurnVideoEffect.windowOf(mapOf("durationUs" to 0)))
    }

    @Test
    fun keepsTheSeedSmallEnoughForTheShadersHash() {
        assertEquals(0f, FilmBurnVideoEffect.seedOf(emptyMap()), 0f)
        assertEquals(7f, FilmBurnVideoEffect.seedOf(mapOf("seed" to 7)), 0f)
        assertEquals(4f, FilmBurnVideoEffect.seedOf(mapOf("seed" to 260)), 0f)
        assertEquals(255f, FilmBurnVideoEffect.seedOf(mapOf("seed" to -1)), 0f)
        assertEquals(64f, FilmBurnVideoEffect.seedOf(mapOf("seed" to 2_147_483_712L)), 0f)
    }
}
